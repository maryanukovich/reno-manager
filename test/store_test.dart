import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/core/media/photo_picker.dart';
import 'package:reno_manager/data/collection_repository.dart';
import 'package:reno_manager/data/renovation_backend.dart';
import 'package:reno_manager/data/settings_repository.dart';
import 'package:reno_manager/data/storage/file_storage_repository.dart';
import 'package:reno_manager/models/catalogs.dart';
import 'package:reno_manager/models/expense.dart';
import 'package:reno_manager/models/renovation_settings.dart';
import 'package:reno_manager/models/repair_project.dart';
import 'package:reno_manager/models/repair_task.dart';
import 'package:reno_manager/state/renovation_store.dart';

/// Репозиторій проєктів, який можна змусити завершуватися помилкою (імітує збій хмари).
class _FailingProjects extends InMemoryCollectionRepository<RepairProject> {
  _FailingProjects() : super(idOf: (e) => e.id);

  bool fail = false;

  @override
  Future<void> add(RepairProject item) async {
    if (fail) throw StateError('cloud unavailable');
    await super.add(item);
  }
}

/// Репозиторій робіт, який не дає видаляти (збій посеред каскадного видалення).
class _FailingTasks extends InMemoryCollectionRepository<RepairTask> {
  _FailingTasks() : super(idOf: (e) => e.id);

  bool failDelete = false;

  @override
  Future<void> deleteAll(Iterable<String> ids) async {
    if (failDelete) throw StateError('cloud unavailable');
    await super.deleteAll(ids);
  }
}

PickedPhoto _photo({String name = 'kitchen.jpg', int size = 10, String type = 'image/jpeg'}) =>
    PickedPhoto(name: name, bytes: Uint8List(size), contentType: type);

void main() {
  late InMemoryRenovationCloud cloud;
  late InMemorySettingsRepository settings;
  late InMemoryFileStorage storage;
  late RenovationStore store;

  setUp(() async {
    cloud = InMemoryRenovationCloud();
    settings = InMemorySettingsRepository();
    storage = InMemoryFileStorage();
    store = RenovationStore(
      backendFactory: cloud.backendFor,
      settingsRepository: settings,
      storage: storage,
    );
    await store.bindUser('u1');
  });

  tearDown(() => store.dispose());

  group('Завантаження', () {
    test('для нового користувача створюються початкові дані в хмарі', () async {
      expect(store.isReady, isTrue);
      expect(store.projects, isNotEmpty);
      final backend = cloud.backendFor('u1');
      expect(await backend.user.isSeeded(), isTrue);
      expect((await backend.loadAll()).projects.length, store.projects.length);
    });

    test('початкові дані створюються лише один раз', () async {
      await store.deleteProject(store.projects.first.id);
      final after = store.projects.length;
      final again = RenovationStore(
        backendFactory: cloud.backendFor,
        settingsRepository: settings,
      );
      await again.bindUser('u1');
      expect(again.projects.length, after);
      again.dispose();
    });

    test('помилка читання з хмари переводить стан у error', () async {
      final broken = RenovationStore(
        backendFactory: (uid) => throw StateError('no network'),
        settingsRepository: settings,
      );
      await broken.bindUser('u9');
      expect(broken.hasError, isTrue);
      expect(broken.errorMessage, isNotNull);
      broken.dispose();
    });

    test('дані різних користувачів не змішуються', () async {
      await store.saveProject(_project('px', 'Лише для першого'));
      await store.bindUser('u2');
      expect(store.projects.any((p) => p.id == 'px'), isFalse);
      await store.bindUser('u1');
      expect(store.projects.any((p) => p.id == 'px'), isTrue);
    });

    test('вихід очищує стан', () async {
      await store.bindUser(null);
      expect(store.projects, isEmpty);
      expect(store.status, DataStatus.idle);
    });
  });

  group('Створення, редагування, видалення', () {
    test('проєкт: створення робить його поточним', () async {
      await store.saveProject(_project('new', 'Новий'));
      expect(store.activeProject?.id, 'new');
    });

    test('проєкт: редагування змінює запис, а не додає новий', () async {
      final before = store.projects.length;
      final first = store.projects.first;
      await store.saveProject(first.copyWith(name: 'Інша назва'));
      expect(store.projects.length, before);
      expect(store.projectById(first.id)?.name, 'Інша назва');
    });

    test('видалення проєкту каскадно видаляє його дані', () async {
      final id = store.activeProject!.id;
      await store.deleteProject(id);
      expect(store.projectById(id), isNull);
      expect(store.roomsOf(id), isEmpty);
      expect(store.tasksOf(id), isEmpty);
      expect(store.expensesOf(id), isEmpty);
      expect(store.materialsOf(id), isEmpty);
      expect(store.activeProject?.id, isNot(id));
    });

    test('приміщення: видалення прибирає роботи і відв’язує витрати', () async {
      final room = store.rooms.firstWhere(
        (r) => store.tasks.any((t) => t.roomId == r.id &&
            store.expenses.any((e) => e.taskId == t.id)),
      );
      final taskIds =
          store.tasks.where((t) => t.roomId == room.id).map((t) => t.id).toSet();
      await store.deleteRoom(room.id);
      expect(store.roomById(room.id), isNull);
      expect(store.tasks.any((t) => taskIds.contains(t.id)), isFalse);
      expect(store.expenses.any((e) => taskIds.contains(e.taskId)), isFalse);
    });

    test('робота та витрата: додавання змінює бюджет', () async {
      final spentBefore = store.spent;
      final room = store.rooms.first;
      await store.saveTask(RepairTask(
        id: 'tt',
        projectId: store.activeProject!.id,
        roomId: room.id,
        title: 'Тест',
        description: '',
        stage: Catalogs.stages.first,
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 2),
        status: TaskStatus.planned,
      ));
      await store.saveExpense(Expense(
        id: 'ee',
        projectId: store.activeProject!.id,
        title: 'Тест',
        description: '',
        category: Catalogs.expenseCategories.first,
        amount: 1000,
        date: DateTime(2026, 1, 1),
        taskId: 'tt',
      ));
      expect(store.spent, spentBefore + 1000);
      expect(store.remaining, store.budget - store.spent);

      await store.deleteTask('tt');
      expect(store.taskById('tt'), isNull);
      expect(store.expenseById('ee')?.taskId, isNull);
      await store.deleteExpense('ee');
      expect(store.spent, spentBefore);
    });

    test('матеріали: додавання, зміна та видалення', () async {
      final item = store.materials.first;
      await store.saveMaterial(item.copyWith(quantity: 2, price: 10));
      expect(store.materialById(item.id)?.total, 20);
      await store.deleteMaterial(item.id);
      expect(store.materialById(item.id), isNull);
    });

    test('помилка запису в хмару не змінює стан', () async {
      final failing = _FailingProjects();
      final base = InMemoryRenovationCloud();
      final other = RenovationStore(
        backendFactory: (uid) {
          final b = base.backendFor(uid);
          return RenovationBackend(
            user: b.user,
            projects: failing,
            rooms: b.rooms,
            tasks: b.tasks,
            expenses: b.expenses,
            materials: b.materials,
            photos: b.photos,
          );
        },
        settingsRepository: InMemorySettingsRepository(),
      );
      await other.bindUser('u1');
      final before = other.projects.length;
      failing.fail = true;
      await expectLater(
        other.saveProject(_project('bad', 'Не збережеться')),
        throwsA(isA<StateError>()),
      );
      expect(other.projects.length, before);
      other.dispose();
    });

    test('збій посеред каскадного видалення: стан узгоджується з хмарою',
        () async {
      final tasks = _FailingTasks();
      final base = InMemoryRenovationCloud();
      final other = RenovationStore(
        backendFactory: (uid) {
          final b = base.backendFor(uid);
          return RenovationBackend(
            user: b.user,
            projects: b.projects,
            rooms: b.rooms,
            tasks: tasks,
            expenses: b.expenses,
            materials: b.materials,
            photos: b.photos,
          );
        },
        settingsRepository: InMemorySettingsRepository(),
      );
      await other.bindUser('u1');
      final room = other.rooms.firstWhere(
        (r) => other.tasks.any((t) => t.roomId == r.id),
      );
      tasks.failDelete = true;
      await expectLater(other.deleteRoom(room.id), throwsStateError);
      // Приміщення в хмарі лишилось, отже, і в стані воно є.
      expect(other.roomById(room.id), isNotNull);
      other.dispose();
    });
  });

  group('Фільтрація та сортування', () {
    test('фільтр робіт за статусом', () {
      final done = store.filteredTasks(status: TaskStatus.done);
      expect(done, isNotEmpty);
      expect(done.every((t) => t.status == TaskStatus.done), isTrue);
    });

    test('фільтр робіт за приміщенням', () {
      final room = store.rooms.first;
      final list = store.filteredTasks(roomId: room.id);
      expect(list.every((t) => t.roomId == room.id), isTrue);
    });

    test('сортування робіт за строком і за назвою', () async {
      var list = store.filteredTasks();
      for (var i = 1; i < list.length; i++) {
        expect(list[i - 1].endDate.compareTo(list[i].endDate) <= 0, isTrue);
      }
      await store.setTaskSort(TaskSort.title);
      list = store.filteredTasks();
      for (var i = 1; i < list.length; i++) {
        expect(
          list[i - 1].title.toLowerCase().compareTo(list[i].title.toLowerCase()) <= 0,
          isTrue,
        );
      }
    });

    test('фільтр і сортування витрат', () async {
      final category = store.expenses.first.category;
      await store.setExpenseSort(ExpenseSort.amountDesc);
      final list = store.filteredExpenses(category: category);
      expect(list.every((e) => e.category == category), isTrue);
      for (var i = 1; i < list.length; i++) {
        expect(list[i - 1].amount >= list[i].amount, isTrue);
      }
    });

    test('сортування матеріалів за вартістю', () async {
      await store.setMaterialSort(MaterialSort.totalDesc);
      final list = store.sortedMaterials();
      for (var i = 1; i < list.length; i++) {
        expect(list[i - 1].total >= list[i].total, isTrue);
      }
    });
  });

  group('Налаштування', () {
    test('вибраний проєкт і сортування зберігаються у сховищі', () async {
      final second = store.projects.last;
      await store.setActiveProject(second.id);
      await store.setTaskSort(TaskSort.status);

      final reloaded = RenovationStore(
        backendFactory: cloud.backendFor,
        settingsRepository: settings,
      );
      await reloaded.bindUser('u1');
      expect(reloaded.activeProject?.id, second.id);
      expect(reloaded.settings.taskSort, TaskSort.status);
      reloaded.dispose();
    });

    test('скидання повертає початкові дані', () async {
      await store.deleteProject(store.activeProject!.id);
      await store.resetToSeed();
      expect(store.projects.length, 2);
      expect(store.settings.taskSort, TaskSort.deadline);
    });
  });

  group('Фотографії', () {
    test('додавання: файл потрапляє у сховище, метадані в хмару', () async {
      final room = store.rooms.first;
      final photo = await store.addPhoto(file: _photo(), roomId: room.id);
      expect(store.photosOfRoom(room.id).single.id, photo.id);
      expect(storage.files.containsKey(photo.storagePath), isTrue);
      expect(photo.storagePath.startsWith('u1/'), isTrue);
      final inCloud = (await cloud.backendFor('u1').loadAll()).photos;
      expect(inCloud.single.fileName, 'kitchen.jpg');
    });

    test('небезпечні символи в назві файлу замінюються', () async {
      final photo = await store.addPhoto(
        file: _photo(name: 'моя фотка (1).jpg'),
        roomId: store.rooms.first.id,
      );
      expect(photo.storagePath.contains(' '), isFalse);
      expect(photo.fileName, 'моя фотка (1).jpg');
    });

    test('фото роботи пов’язується з роботою', () async {
      final task = store.tasks.first;
      await store.addPhoto(file: _photo(), taskId: task.id);
      expect(store.photosOfTask(task.id), hasLength(1));
      expect(store.photosOfRoom(task.roomId), isEmpty);
    });

    test('невірний формат і завеликий файл відхиляються', () async {
      final roomId = store.rooms.first.id;
      await expectLater(
        store.addPhoto(file: _photo(type: 'application/pdf'), roomId: roomId),
        throwsA(isA<PhotoException>()),
      );
      await expectLater(
        store.addPhoto(file: _photo(size: kMaxPhotoBytes + 1), roomId: roomId),
        throwsA(isA<PhotoException>()),
      );
      expect(storage.files, isEmpty);
    });

    test('без налаштованого сховища додавання неможливе', () async {
      final noStorage = RenovationStore(
        backendFactory: cloud.backendFor,
        settingsRepository: settings,
      );
      await noStorage.bindUser('u1');
      expect(noStorage.storageAvailable, isFalse);
      await expectLater(
        noStorage.addPhoto(file: _photo(), roomId: noStorage.rooms.first.id),
        throwsA(isA<PhotoException>()),
      );
      noStorage.dispose();
    });

    test('помилка завантаження файлу не створює запису', () async {
      storage.failUpload = true;
      await expectLater(
        store.addPhoto(file: _photo(), roomId: store.rooms.first.id),
        throwsA(isA<StorageException>()),
      );
      expect(store.photos, isEmpty);
    });

    test('видалення прибирає запис і файл', () async {
      final photo =
          await store.addPhoto(file: _photo(), roomId: store.rooms.first.id);
      await store.deletePhoto(photo.id);
      expect(store.photoById(photo.id), isNull);
      expect(storage.files, isEmpty);
      expect((await cloud.backendFor('u1').loadAll()).photos, isEmpty);
    });

    test('видалення приміщення каскадно прибирає фото приміщення та його робіт',
        () async {
      final room = store.rooms.firstWhere(
        (r) => store.tasks.any((t) => t.roomId == r.id),
      );
      final task = store.tasks.firstWhere((t) => t.roomId == room.id);
      await store.addPhoto(file: _photo(), roomId: room.id);
      await store.addPhoto(file: _photo(name: 'b.jpg'), taskId: task.id);
      expect(storage.files, hasLength(2));

      await store.deleteRoom(room.id);
      expect(store.photos, isEmpty);
      expect(storage.files, isEmpty);
    });

    test('видалення проєкту прибирає всі його фото', () async {
      final project = store.activeProject!;
      await store.addPhoto(file: _photo(), roomId: store.rooms.first.id);
      await store.deleteProject(project.id);
      expect(store.photos, isEmpty);
      expect(storage.files, isEmpty);
    });
  });
}

RepairProject _project(String id, String name) => RepairProject(
      id: id,
      name: name,
      description: '',
      address: 'Львів',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 6, 1),
      budget: 1000,
    );
