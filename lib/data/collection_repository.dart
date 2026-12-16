import '../models/expense.dart';
import '../models/material_item.dart';
import '../models/photo.dart';
import '../models/repair_project.dart';
import '../models/repair_task.dart';
import '../models/room.dart';

/// Контракт репозиторію однієї колекції даних (CRUD).
///
/// Репозиторій приховує, де саме лежать дані (Cloud Firestore, пам’ять у тестах),
/// тому стан застосунку й екрани від цього не залежать.
abstract interface class CollectionRepository<T> {
  /// Усі документи колекції.
  Future<List<T>> getAll();

  /// Створює документ (з ідентифікатором самого об’єкта).
  Future<void> add(T item);

  /// Оновлює наявний документ; якщо документа немає, завершується помилкою.
  Future<void> update(T item);

  Future<void> delete(String id);

  // Пакетні операції для каскадних змін (виконуються однією транзакцією-пакетом).
  Future<void> addAll(List<T> items);
  Future<void> updateAll(List<T> items);
  Future<void> deleteAll(Iterable<String> ids);
}

typedef ProjectsRepository = CollectionRepository<RepairProject>;
typedef RoomsRepository = CollectionRepository<Room>;
typedef TasksRepository = CollectionRepository<RepairTask>;
typedef ExpensesRepository = CollectionRepository<Expense>;
typedef MaterialsRepository = CollectionRepository<MaterialItem>;
typedef PhotosRepository = CollectionRepository<Photo>;

/// Реалізація в пам’яті (для тестів і запуску без хмари).
class InMemoryCollectionRepository<T> implements CollectionRepository<T> {
  InMemoryCollectionRepository({required this.idOf});

  final String Function(T item) idOf;
  final Map<String, T> _items = {};

  @override
  Future<List<T>> getAll() async => _items.values.toList();

  @override
  Future<void> add(T item) async {
    _items[idOf(item)] = item;
  }

  @override
  Future<void> update(T item) async {
    final id = idOf(item);
    if (!_items.containsKey(id)) {
      throw StateError('Документ $id не знайдено');
    }
    _items[id] = item;
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }

  @override
  Future<void> addAll(List<T> items) async {
    for (final item in items) {
      await add(item);
    }
  }

  @override
  Future<void> updateAll(List<T> items) async {
    for (final item in items) {
      await update(item);
    }
  }

  @override
  Future<void> deleteAll(Iterable<String> ids) async {
    for (final id in ids.toList()) {
      await delete(id);
    }
  }
}
