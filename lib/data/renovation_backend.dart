import '../models/expense.dart';
import '../models/material_item.dart';
import '../models/photo.dart';
import '../models/renovation_data.dart';
import '../models/repair_project.dart';
import '../models/repair_task.dart';
import '../models/room.dart';
import 'collection_repository.dart';

/// Документ користувача `users/{uid}`: зберігає службові відомості
/// (чи вже створено початкові дані для цього облікового запису).
abstract interface class UserDocumentRepository {
  Future<bool> isSeeded();
  Future<void> markSeeded();
}

/// Набір репозиторіїв усіх колекцій одного користувача.
class RenovationBackend {
  const RenovationBackend({
    required this.user,
    required this.projects,
    required this.rooms,
    required this.tasks,
    required this.expenses,
    required this.materials,
    required this.photos,
  });

  final UserDocumentRepository user;
  final ProjectsRepository projects;
  final RoomsRepository rooms;
  final TasksRepository tasks;
  final ExpensesRepository expenses;
  final MaterialsRepository materials;
  final PhotosRepository photos;

  /// Завантажує всі колекції паралельно.
  Future<RenovationData> loadAll() async {
    final results = await Future.wait<Object>([
      projects.getAll(),
      rooms.getAll(),
      tasks.getAll(),
      expenses.getAll(),
      materials.getAll(),
      photos.getAll(),
    ]);
    return RenovationData(
      projects: results[0] as List<RepairProject>,
      rooms: results[1] as List<Room>,
      tasks: results[2] as List<RepairTask>,
      expenses: results[3] as List<Expense>,
      materials: results[4] as List<MaterialItem>,
      photos: results[5] as List<Photo>,
    );
  }

  /// Записує набір даних у хмару (початкові дані нового користувача).
  Future<void> writeAll(RenovationData data) async {
    await Future.wait<void>([
      projects.addAll(data.projects),
      rooms.addAll(data.rooms),
      tasks.addAll(data.tasks),
      expenses.addAll(data.expenses),
      materials.addAll(data.materials),
      photos.addAll(data.photos),
    ]);
  }

  /// Видаляє всі документи користувача (крім службового).
  Future<void> clearAll() async {
    final current = await loadAll();
    await Future.wait<void>([
      projects.deleteAll(current.projects.map((e) => e.id)),
      rooms.deleteAll(current.rooms.map((e) => e.id)),
      tasks.deleteAll(current.tasks.map((e) => e.id)),
      expenses.deleteAll(current.expenses.map((e) => e.id)),
      materials.deleteAll(current.materials.map((e) => e.id)),
      photos.deleteAll(current.photos.map((e) => e.id)),
    ]);
  }
}

/// Створює набір репозиторіїв для користувача з указаним uid.
typedef BackendFactory = RenovationBackend Function(String uid);

class _InMemoryUserDocument implements UserDocumentRepository {
  bool _seeded = false;

  @override
  Future<bool> isSeeded() async => _seeded;

  @override
  Future<void> markSeeded() async {
    _seeded = true;
  }
}

/// «Хмара» в пам’яті: для кожного uid повертає той самий набір репозиторіїв.
class InMemoryRenovationCloud {
  final Map<String, RenovationBackend> _byUid = {};

  RenovationBackend backendFor(String uid) => _byUid.putIfAbsent(
        uid,
        () => RenovationBackend(
          user: _InMemoryUserDocument(),
          projects: InMemoryCollectionRepository<RepairProject>(idOf: (e) => e.id),
          rooms: InMemoryCollectionRepository<Room>(idOf: (e) => e.id),
          tasks: InMemoryCollectionRepository<RepairTask>(idOf: (e) => e.id),
          expenses: InMemoryCollectionRepository<Expense>(idOf: (e) => e.id),
          materials: InMemoryCollectionRepository<MaterialItem>(idOf: (e) => e.id),
          photos: InMemoryCollectionRepository<Photo>(idOf: (e) => e.id),
        ),
      );
}
