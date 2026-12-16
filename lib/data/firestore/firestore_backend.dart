import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/expense.dart';
import '../../models/material_item.dart';
import '../../models/photo.dart';
import '../../models/repair_project.dart';
import '../../models/repair_task.dart';
import '../../models/room.dart';
import '../collection_repository.dart';
import '../renovation_backend.dart';
import '../sync_status.dart';

/// Скільки чекати відповіді сервера на читання, перш ніж взяти дані з
/// локального кешу (офлайн-режим).
const Duration kCloudTimeout = Duration(seconds: 8);

/// Додає до документа службове поле `updatedAt` (час сервера). Це час останньої
/// зміни: за нього видно, яка версія документа «перемогла» під час конфлікту.
Map<String, dynamic> _withStamp(Map<String, dynamic> json) =>
    {...json, 'updatedAt': FieldValue.serverTimestamp()};

/// Репозиторій однієї колекції Cloud Firestore.
///
/// Об’єкти перетворюються на `Map` через `toJson` / `fromJson` моделей.
/// Документ має той самий ідентифікатор, що й об’єкт.
class FirestoreCollectionRepository<T> implements CollectionRepository<T> {
  FirestoreCollectionRepository({
    required this.collection,
    required this.toJson,
    required this.fromJson,
    required this.idOf,
  });

  final CollectionReference<Map<String, dynamic>> collection;
  final Map<String, dynamic> Function(T item) toJson;
  final T Function(Map<String, dynamic> json) fromJson;
  final String Function(T item) idOf;

  /// Firestore дозволяє до 500 операцій в одному пакеті (batch).
  static const int _batchLimit = 400;

  /// Читає колекцію. Без зв’язку з сервером дані беруться з локального кешу.
  @override
  Future<List<T>> getAll() async {
    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await collection.get().timeout(kCloudTimeout);
    } on TimeoutException {
      snapshot = await collection.get(const GetOptions(source: Source.cache));
    }
    return snapshot.docs.map((doc) => fromJson(doc.data())).toList();
  }

  // Записи: Firestore одразу зберігає зміну в локальному кеші, а на сервер
  // відправляє, коли є зв’язок. Конфлікти (однієї й тієї самої зміни з різних
  // пристроїв) розв’язуються за принципом «остання зміна перемагає» на рівні
  // документа; час зміни зберігається в `updatedAt`.
  @override
  Future<void> add(T item) => writeOrQueue(
      collection.doc(idOf(item)).set(_withStamp(toJson(item))));

  @override
  Future<void> update(T item) => writeOrQueue(
      collection.doc(idOf(item)).update(_withStamp(toJson(item))));

  @override
  Future<void> delete(String id) => writeOrQueue(collection.doc(id).delete());

  @override
  Future<void> addAll(List<T> items) => _runBatches<T>(
        items,
        (batch, item) =>
            batch.set(collection.doc(idOf(item)), _withStamp(toJson(item))),
      );

  @override
  Future<void> updateAll(List<T> items) => _runBatches<T>(
        items,
        (batch, item) =>
            batch.update(collection.doc(idOf(item)), _withStamp(toJson(item))),
      );

  @override
  Future<void> deleteAll(Iterable<String> ids) => _runBatches<String>(
        ids.toList(),
        (batch, id) => batch.delete(collection.doc(id)),
      );

  Future<void> _runBatches<E>(
    List<E> items,
    void Function(WriteBatch batch, E item) apply,
  ) async {
    for (var start = 0; start < items.length; start += _batchLimit) {
      final end = start + _batchLimit > items.length
          ? items.length
          : start + _batchLimit;
      final batch = collection.firestore.batch();
      for (final item in items.sublist(start, end)) {
        apply(batch, item);
      }
      await writeOrQueue(batch.commit());
    }
  }
}

/// Документ `users/{uid}` у Cloud Firestore.
class FirestoreUserDocumentRepository implements UserDocumentRepository {
  FirestoreUserDocumentRepository(this._doc);

  final DocumentReference<Map<String, dynamic>> _doc;

  @override
  Future<bool> isSeeded() async {
    DocumentSnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await _doc.get().timeout(kCloudTimeout);
    } on TimeoutException {
      snapshot = await _doc.get(const GetOptions(source: Source.cache));
    }
    // Документа немає в кеші й сервер недоступний: невідомо, чи є дані в хмарі.
    // Початкові дані записувати не можна, щоб не затерти справжні.
    if (!snapshot.exists && snapshot.metadata.isFromCache) {
      throw StateError('Немає зв’язку з хмарою');
    }
    return snapshot.data()?['seeded'] == true;
  }

  @override
  Future<void> markSeeded() => writeOrQueue(_doc.set(
        {'seeded': true, 'seededAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      ));
}

/// Будує набір Firestore-репозиторіїв для користувача.
///
/// Структура бази: `users/{uid}` + підколекції `projects`, `rooms`, `tasks`,
/// `expenses`, `materials`, `photos`.
class FirestoreBackendFactory {
  FirestoreBackendFactory({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  RenovationBackend backendFor(String uid) {
    final userDoc = _db.collection('users').doc(uid);
    CollectionReference<Map<String, dynamic>> sub(String name) =>
        userDoc.collection(name);

    return RenovationBackend(
      user: FirestoreUserDocumentRepository(userDoc),
      projects: FirestoreCollectionRepository<RepairProject>(
        collection: sub('projects'),
        toJson: (e) => e.toJson(),
        fromJson: RepairProject.fromJson,
        idOf: (e) => e.id,
      ),
      rooms: FirestoreCollectionRepository<Room>(
        collection: sub('rooms'),
        toJson: (e) => e.toJson(),
        fromJson: Room.fromJson,
        idOf: (e) => e.id,
      ),
      tasks: FirestoreCollectionRepository<RepairTask>(
        collection: sub('tasks'),
        toJson: (e) => e.toJson(),
        fromJson: RepairTask.fromJson,
        idOf: (e) => e.id,
      ),
      expenses: FirestoreCollectionRepository<Expense>(
        collection: sub('expenses'),
        toJson: (e) => e.toJson(),
        fromJson: Expense.fromJson,
        idOf: (e) => e.id,
      ),
      materials: FirestoreCollectionRepository<MaterialItem>(
        collection: sub('materials'),
        toJson: (e) => e.toJson(),
        fromJson: MaterialItem.fromJson,
        idOf: (e) => e.id,
      ),
      photos: FirestoreCollectionRepository<Photo>(
        collection: sub('photos'),
        toJson: (e) => e.toJson(),
        fromJson: Photo.fromJson,
        idOf: (e) => e.id,
      ),
    );
  }
}
