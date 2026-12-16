import 'package:flutter/foundation.dart';

import '../core/media/photo_picker.dart';
import '../data/renovation_backend.dart';
import '../data/seed_data.dart';
import '../data/settings_repository.dart';
import '../data/storage/file_storage_repository.dart';
import '../models/expense.dart';
import '../models/material_item.dart';
import '../models/photo.dart';
import '../models/renovation_data.dart';
import '../models/renovation_settings.dart';
import '../models/repair_project.dart';
import '../models/repair_task.dart';
import '../models/room.dart';
import '../core/config/app_logger.dart';

/// Стан завантаження даних.
enum DataStatus { idle, loading, ready, error }

typedef IdGenerator = String Function(String prefix);

/// Помилка додавання фотографії з текстом, придатним для показу користувачеві.
class PhotoException implements Exception {
  const PhotoException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Дозволені формати фотографій і максимальний розмір файлу.
const Set<String> kAllowedPhotoTypes = {'image/jpeg', 'image/png', 'image/webp'};
const int kMaxPhotoBytes = 5 * 1024 * 1024;

/// Спільний стан застосунку (app state): проєкти, приміщення, роботи, витрати,
/// матеріали, фотографії та налаштування. Реалізований через ChangeNotifier
/// (Provider).
///
/// Дані живуть у хмарі (Cloud Firestore) і читаються через репозиторії
/// ([RenovationBackend]); файли фотографій лежать у [FileStorageRepository].
/// Усі зміни спочатку записуються в хмару й лише після успіху потрапляють у
/// стан, тому інтерфейс ніколи не показує даних, яких не збережено.
class RenovationStore extends ChangeNotifier {
  RenovationStore({
    required BackendFactory backendFactory,
    required SettingsRepository settingsRepository,
    FileStorageRepository? storage,
    IdGenerator? idGenerator,
  })  : _backendFactory = backendFactory,
        _settingsRepository = settingsRepository,
        _storage = storage,
        _idGenerator = idGenerator ?? _defaultId;

  static int _counter = 0;
  static String _defaultId(String prefix) =>
      '$prefix${DateTime.now().microsecondsSinceEpoch}_${_counter++}';

  final BackendFactory _backendFactory;
  final SettingsRepository _settingsRepository;
  final FileStorageRepository? _storage;
  final IdGenerator _idGenerator;

  RenovationBackend? _backend;
  String? _uid;
  RenovationData _data = RenovationData.empty;
  RenovationSettings _settings = const RenovationSettings();
  DataStatus _status = DataStatus.idle;
  String? _errorMessage;
  bool _disposed = false;

  // ------------------------------------------------------------------ стан

  DataStatus get status => _status;
  bool get isLoading => _status == DataStatus.loading;
  bool get hasError => _status == DataStatus.error;
  bool get isReady => _status == DataStatus.ready;
  String? get errorMessage => _errorMessage;
  RenovationSettings get settings => _settings;

  String newId(String prefix) => _idGenerator(prefix);

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // ------------------------------------------------------------ завантаження

  /// Підключає сховище до користувача: завантажує його дані (або створює
  /// початкові) і налаштування. Для `null` (вихід) стан очищується.
  Future<void> bindUser(String? uid) async {
    if (uid == _uid && (_status == DataStatus.ready || _status == DataStatus.loading)) {
      return;
    }
    _uid = uid;
    if (uid == null) {
      _backend = null;
      _data = RenovationData.empty;
      _settings = const RenovationSettings();
      _status = DataStatus.idle;
      _errorMessage = null;
      notifyListeners();
      return;
    }
    await _load(uid);
  }

  /// Повторне завантаження (наприклад, після помилки).
  Future<void> reload() async {
    final uid = _uid;
    if (uid != null) await _load(uid);
  }

  Future<void> _load(String uid) async {
    _status = DataStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final backend = _backendFactory(uid);
      _backend = backend;
      // Перший вхід: у хмарі ще порожньо, тож створюємо початкові дані.
      if (!await backend.user.isSeeded()) {
        await backend.writeAll(SeedData.create());
        await backend.user.markSeeded();
      }
      final data = await backend.loadAll();
      final settings = await _settingsRepository.loadSettings(uid);
      if (_uid != uid) return;
      _data = data;
      _settings = settings;
      _status = DataStatus.ready;
    } catch (error) {
      if (_uid != uid) return;
      appLog('RenovationStore load error: $error');
      _status = DataStatus.error;
      _errorMessage = 'Не вдалося завантажити дані з хмари.';
    }
    notifyListeners();
  }

  /// Замінює дані користувача початковими (для виходу з помилки читання).
  Future<void> resetToSeed() async {
    final uid = _uid;
    final backend = _backend;
    if (uid == null || backend == null) return;
    _status = DataStatus.loading;
    notifyListeners();
    try {
      final oldPhotos = _data.photos.map((p) => p.storagePath).toList();
      await backend.clearAll();
      final data = SeedData.create();
      await backend.writeAll(data);
      await backend.user.markSeeded();
      await _settingsRepository.saveSettings(uid, const RenovationSettings());
      await _deleteFilesQuietly(oldPhotos);
      _data = data;
      _settings = const RenovationSettings();
      _status = DataStatus.ready;
      _errorMessage = null;
    } catch (error) {
      appLog('RenovationStore reset error: $error');
      _status = DataStatus.error;
      _errorMessage = 'Не вдалося скинути дані.';
    }
    notifyListeners();
  }

  // ------------------------------------------------------------------ запити

  List<RepairProject> get projects => _data.projects;

  /// Поточний проєкт: вибраний користувачем або перший зі списку.
  RepairProject? get activeProject {
    final id = _settings.activeProjectId;
    for (final project in _data.projects) {
      if (project.id == id) return project;
    }
    return _data.projects.isEmpty ? null : _data.projects.first;
  }

  RepairProject? projectById(String id) {
    for (final project in _data.projects) {
      if (project.id == id) return project;
    }
    return null;
  }

  List<Room> roomsOf(String projectId) =>
      _data.rooms.where((r) => r.projectId == projectId).toList();

  List<RepairTask> tasksOf(String projectId) =>
      _data.tasks.where((t) => t.projectId == projectId).toList();

  List<Expense> expensesOf(String projectId) =>
      _data.expenses.where((e) => e.projectId == projectId).toList();

  List<MaterialItem> materialsOf(String projectId) =>
      _data.materials.where((m) => m.projectId == projectId).toList();

  List<Photo> get photos => _data.photos;

  /// Фотографії приміщення (спочатку найновіші).
  List<Photo> photosOfRoom(String roomId) => _photosWhere((p) => p.roomId == roomId);

  /// Фотографії ремонтної роботи (спочатку найновіші).
  List<Photo> photosOfTask(String taskId) => _photosWhere((p) => p.taskId == taskId);

  List<Photo> _photosWhere(bool Function(Photo) test) =>
      _data.photos.where(test).toList()
        ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));

  Photo? photoById(String id) {
    for (final photo in _data.photos) {
      if (photo.id == id) return photo;
    }
    return null;
  }

  /// Чи налаштовано хмарне сховище файлів (інакше додавання фото вимкнено).
  bool get storageAvailable => _storage != null;

  double spentOn(String projectId) =>
      expensesOf(projectId).fold(0.0, (sum, e) => sum + e.amount);

  /// Частка виконаних робіт проєкту (0..1).
  double progressOf(String projectId) {
    final list = tasksOf(projectId);
    if (list.isEmpty) return 0;
    final done = list.where((t) => t.status == TaskStatus.done).length;
    return done / list.length;
  }

  Room? roomById(String id) {
    for (final room in _data.rooms) {
      if (room.id == id) return room;
    }
    return null;
  }

  RepairTask? taskById(String? id) {
    if (id == null) return null;
    for (final task in _data.tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  Expense? expenseById(String id) {
    for (final expense in _data.expenses) {
      if (expense.id == id) return expense;
    }
    return null;
  }

  MaterialItem? materialById(String id) {
    for (final item in _data.materials) {
      if (item.id == id) return item;
    }
    return null;
  }

  // Дані поточного проєкту.
  List<Room> get rooms {
    final project = activeProject;
    return project == null ? const [] : roomsOf(project.id);
  }

  List<RepairTask> get tasks {
    final project = activeProject;
    return project == null ? const [] : tasksOf(project.id);
  }

  List<Expense> get expenses {
    final project = activeProject;
    return project == null ? const [] : expensesOf(project.id);
  }

  List<MaterialItem> get materials {
    final project = activeProject;
    return project == null ? const [] : materialsOf(project.id);
  }

  double get budget => activeProject?.budget ?? 0;
  double get spent {
    final project = activeProject;
    return project == null ? 0 : spentOn(project.id);
  }

  double get remaining => budget - spent;
  double get progress {
    final project = activeProject;
    return project == null ? 0 : progressOf(project.id);
  }

  /// Роботи поточного проєкту з фільтром за статусом і приміщенням та
  /// сортуванням за налаштуванням користувача.
  List<RepairTask> filteredTasks({TaskStatus? status, String? roomId}) {
    final list = tasks
        .where((t) => status == null || t.status == status)
        .where((t) => roomId == null || t.roomId == roomId)
        .toList();
    list.sort(_taskComparator(_settings.taskSort));
    return list;
  }

  /// Витрати поточного проєкту з фільтром за категорією та сортуванням.
  List<Expense> filteredExpenses({String? category}) {
    final list =
        expenses.where((e) => category == null || e.category == category).toList();
    list.sort(_expenseComparator(_settings.expenseSort));
    return list;
  }

  List<MaterialItem> sortedMaterials() {
    final list = materials.toList();
    list.sort(_materialComparator(_settings.materialSort));
    return list;
  }

  /// Невиконані роботи поточного проєкту, найближчі за строком.
  List<RepairTask> upcomingTasks({int limit = 4}) {
    final list = tasks.where((t) => t.status != TaskStatus.done).toList()
      ..sort((a, b) => a.endDate.compareTo(b.endDate));
    return list.take(limit).toList();
  }

  static int _statusRank(TaskStatus status) => switch (status) {
        TaskStatus.inProgress => 0,
        TaskStatus.planned => 1,
        TaskStatus.done => 2,
      };

  static Comparator<RepairTask> _taskComparator(TaskSort sort) => switch (sort) {
        TaskSort.deadline => (a, b) => a.endDate.compareTo(b.endDate),
        TaskSort.title => (a, b) =>
            a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        TaskSort.status => (a, b) {
            final byStatus = _statusRank(a.status).compareTo(_statusRank(b.status));
            return byStatus != 0 ? byStatus : a.endDate.compareTo(b.endDate);
          },
      };

  static Comparator<Expense> _expenseComparator(ExpenseSort sort) =>
      switch (sort) {
        ExpenseSort.dateDesc => (a, b) => b.date.compareTo(a.date),
        ExpenseSort.dateAsc => (a, b) => a.date.compareTo(b.date),
        ExpenseSort.amountDesc => (a, b) => b.amount.compareTo(a.amount),
        ExpenseSort.amountAsc => (a, b) => a.amount.compareTo(b.amount),
      };

  static Comparator<MaterialItem> _materialComparator(MaterialSort sort) =>
      switch (sort) {
        MaterialSort.name => (a, b) =>
            a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        MaterialSort.totalDesc => (a, b) => b.total.compareTo(a.total),
      };

  // ------------------------------------------------------- зміна налаштувань

  Future<void> setActiveProject(String id) =>
      _updateSettings(_settings.copyWith(activeProjectId: id));

  Future<void> setTaskSort(TaskSort sort) =>
      _updateSettings(_settings.copyWith(taskSort: sort));

  Future<void> setExpenseSort(ExpenseSort sort) =>
      _updateSettings(_settings.copyWith(expenseSort: sort));

  Future<void> setMaterialSort(MaterialSort sort) =>
      _updateSettings(_settings.copyWith(materialSort: sort));

  /// Налаштування застосовуються одразу, а зберігаються «за можливості»:
  /// збій запису налаштувань не повинен блокувати роботу.
  Future<void> _updateSettings(RenovationSettings next) async {
    _settings = next;
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;
    try {
      await _settingsRepository.saveSettings(uid, next);
    } catch (error) {
      appLog('RenovationStore settings error: $error');
    }
  }

  // --------------------------------------------------------------- створення,
  // ------------------------------------------------ редагування та видалення

  String _requireUid() => _uid ?? (throw StateError('Користувача не вибрано'));

  RenovationBackend _requireBackend() =>
      _backend ?? (throw StateError('Користувача не вибрано'));

  /// Виконує записи в хмару й лише після успіху оновлює стан.
  ///
  /// Якщо серед каскадних записів щось не вдалося, стан не змінюється, а дані
  /// тихо перечитуються з хмари, щоб екран показував реальну картину.
  Future<void> _commit(
    RenovationData next,
    Future<void> Function(RenovationBackend backend) writes, {
    RenovationSettings? settings,
    Iterable<String> filesToDelete = const [],
  }) async {
    final uid = _requireUid();
    final backend = _requireBackend();
    try {
      await writes(backend);
    } catch (_) {
      await _resyncQuietly(backend, uid);
      rethrow;
    }
    _data = next;
    if (settings != null) {
      _settings = settings;
      try {
        await _settingsRepository.saveSettings(uid, settings);
      } catch (error) {
        appLog('RenovationStore settings error: $error');
      }
    }
    notifyListeners();
    await _deleteFilesQuietly(filesToDelete);
  }

  Future<void> _resyncQuietly(RenovationBackend backend, String uid) async {
    try {
      final data = await backend.loadAll();
      if (_uid != uid) return;
      _data = data;
      notifyListeners();
    } catch (error) {
      appLog('RenovationStore resync error: $error');
    }
  }

  /// Видаляє файли зі сховища; збій не блокує роботу (файл можна прибрати пізніше).
  Future<void> _deleteFilesQuietly(Iterable<String> paths) async {
    final storage = _storage;
    if (storage == null) return;
    for (final path in paths) {
      try {
        await storage.delete(path);
      } catch (error) {
        appLog('RenovationStore file delete error: $error');
      }
    }
  }

  static List<T> _upsert<T>(List<T> list, T item, String Function(T) idOf) {
    final id = idOf(item);
    final exists = list.any((e) => idOf(e) == id);
    return exists
        ? [for (final e in list) idOf(e) == id ? item : e]
        : [...list, item];
  }

  /// Додає або оновлює проєкт. Новий проєкт стає поточним.
  Future<void> saveProject(RepairProject project) {
    final isNew = !_data.projects.any((p) => p.id == project.id);
    return _commit(
      _data.copyWith(projects: _upsert(_data.projects, project, (e) => e.id)),
      (b) => isNew ? b.projects.add(project) : b.projects.update(project),
      settings:
          isNew ? _settings.copyWith(activeProjectId: project.id) : null,
    );
  }

  /// Видаляє проєкт разом з усіма його приміщеннями, роботами, витратами,
  /// матеріалами та фотографіями (разом із файлами).
  Future<void> deleteProject(String id) {
    final wasActive = activeProject?.id == id;
    final gone = _data.photos.where((p) => p.projectId == id).toList();
    return _commit(
      RenovationData(
        projects: _data.projects.where((e) => e.id != id).toList(),
        rooms: _data.rooms.where((e) => e.projectId != id).toList(),
        tasks: _data.tasks.where((e) => e.projectId != id).toList(),
        expenses: _data.expenses.where((e) => e.projectId != id).toList(),
        materials: _data.materials.where((e) => e.projectId != id).toList(),
        photos: _data.photos.where((e) => e.projectId != id).toList(),
      ),
      (b) async {
        // Спочатку дочірні записи, наприкінці сам проєкт.
        await b.photos.deleteAll(gone.map((p) => p.id));
        await b.expenses.deleteAll(
            _data.expenses.where((e) => e.projectId == id).map((e) => e.id));
        await b.tasks.deleteAll(
            _data.tasks.where((e) => e.projectId == id).map((e) => e.id));
        await b.rooms.deleteAll(
            _data.rooms.where((e) => e.projectId == id).map((e) => e.id));
        await b.materials.deleteAll(
            _data.materials.where((e) => e.projectId == id).map((e) => e.id));
        await b.projects.delete(id);
      },
      settings: wasActive || _settings.activeProjectId == id
          ? _settings.copyWith(clearActiveProject: true)
          : null,
      filesToDelete: gone.map((p) => p.storagePath),
    );
  }

  Future<void> saveRoom(Room room) {
    final exists = _data.rooms.any((e) => e.id == room.id);
    return _commit(
      _data.copyWith(rooms: _upsert(_data.rooms, room, (e) => e.id)),
      (b) => exists ? b.rooms.update(room) : b.rooms.add(room),
    );
  }

  /// Видаляє приміщення, його роботи та фотографії; витрати цих робіт лишаються
  /// без прив’язки.
  Future<void> deleteRoom(String id) {
    final removedTaskIds =
        _data.tasks.where((t) => t.roomId == id).map((t) => t.id).toSet();
    final unlinked = _unlinkedExpenses(removedTaskIds);
    final gone = _data.photos
        .where((p) => p.roomId == id || removedTaskIds.contains(p.taskId))
        .toList();
    return _commit(
      _data.copyWith(
        rooms: _data.rooms.where((e) => e.id != id).toList(),
        tasks: _data.tasks.where((e) => e.roomId != id).toList(),
        expenses: _replaceExpenses(unlinked),
        photos: _data.photos.where((p) => !gone.contains(p)).toList(),
      ),
      (b) async {
        await b.expenses.updateAll(unlinked);
        await b.photos.deleteAll(gone.map((p) => p.id));
        await b.tasks.deleteAll(removedTaskIds);
        await b.rooms.delete(id);
      },
      filesToDelete: gone.map((p) => p.storagePath),
    );
  }

  Future<void> saveTask(RepairTask task) {
    final exists = _data.tasks.any((e) => e.id == task.id);
    return _commit(
      _data.copyWith(tasks: _upsert(_data.tasks, task, (e) => e.id)),
      (b) => exists ? b.tasks.update(task) : b.tasks.add(task),
    );
  }

  Future<void> deleteTask(String id) {
    final unlinked = _unlinkedExpenses({id});
    final gone = _data.photos.where((p) => p.taskId == id).toList();
    return _commit(
      _data.copyWith(
        tasks: _data.tasks.where((e) => e.id != id).toList(),
        expenses: _replaceExpenses(unlinked),
        photos: _data.photos.where((p) => p.taskId != id).toList(),
      ),
      (b) async {
        await b.expenses.updateAll(unlinked);
        await b.photos.deleteAll(gone.map((p) => p.id));
        await b.tasks.delete(id);
      },
      filesToDelete: gone.map((p) => p.storagePath),
    );
  }

  /// Витрати, що були прив’язані до видалених робіт, у «відв’язаному» вигляді.
  List<Expense> _unlinkedExpenses(Set<String> taskIds) => [
        for (final e in _data.expenses)
          if (taskIds.contains(e.taskId)) e.copyWith(clearTask: true),
      ];

  List<Expense> _replaceExpenses(List<Expense> changed) {
    final byId = {for (final e in changed) e.id: e};
    return [for (final e in _data.expenses) byId[e.id] ?? e];
  }

  Future<void> saveExpense(Expense expense) {
    final exists = _data.expenses.any((e) => e.id == expense.id);
    return _commit(
      _data.copyWith(expenses: _upsert(_data.expenses, expense, (e) => e.id)),
      (b) => exists ? b.expenses.update(expense) : b.expenses.add(expense),
    );
  }

  Future<void> deleteExpense(String id) => _commit(
        _data.copyWith(
          expenses: _data.expenses.where((e) => e.id != id).toList(),
        ),
        (b) => b.expenses.delete(id),
      );

  Future<void> saveMaterial(MaterialItem item) {
    final exists = _data.materials.any((e) => e.id == item.id);
    return _commit(
      _data.copyWith(materials: _upsert(_data.materials, item, (e) => e.id)),
      (b) => exists ? b.materials.update(item) : b.materials.add(item),
    );
  }

  Future<void> deleteMaterial(String id) => _commit(
        _data.copyWith(
          materials: _data.materials.where((e) => e.id != id).toList(),
        ),
        (b) => b.materials.delete(id),
      );

  // ----------------------------------------------------------- фотографії

  static String _safeFileName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return cleaned.isEmpty ? 'photo' : cleaned;
  }

  /// Завантажує фотографію в хмарне сховище та зберігає її метадані в Firestore.
  /// Вкажіть рівно одне з [roomId] або [taskId].
  Future<Photo> addPhoto({
    required PickedPhoto file,
    String? roomId,
    String? taskId,
  }) async {
    assert((roomId == null) != (taskId == null));
    final storage = _storage ??
        (throw const PhotoException('Хмарне сховище файлів не налаштовано.'));
    if (!kAllowedPhotoTypes.contains(file.contentType)) {
      throw const PhotoException('Дозволені формати: JPG, PNG або WebP.');
    }
    if (file.bytes.length > kMaxPhotoBytes) {
      throw const PhotoException('Файл завеликий: максимум 5 МБ.');
    }
    final uid = _requireUid();
    final backend = _requireBackend();
    final projectId = roomId != null
        ? roomById(roomId)?.projectId
        : taskById(taskId)?.projectId;
    if (projectId == null) {
      throw const PhotoException('Не знайдено приміщення або роботу для фото.');
    }

    final id = newId('ph');
    final uploaded = await storage.upload(
      path: '$uid/$id-${_safeFileName(file.name)}',
      bytes: file.bytes,
      contentType: file.contentType,
    );
    final photo = Photo(
      id: id,
      projectId: projectId,
      roomId: roomId,
      taskId: taskId,
      fileName: file.name,
      url: uploaded.url,
      storagePath: uploaded.path,
      uploadedAt: DateTime.now(),
    );
    try {
      await backend.photos.add(photo);
    } catch (_) {
      // Метадані не збережено: прибираємо щойно завантажений файл.
      await _deleteFilesQuietly([uploaded.path]);
      rethrow;
    }
    _data = _data.copyWith(photos: [..._data.photos, photo]);
    notifyListeners();
    return photo;
  }

  /// Видаляє фотографію: запис у Firestore та файл у хмарному сховищі.
  Future<void> deletePhoto(String id) {
    final photo = photoById(id);
    if (photo == null) return Future.value();
    return _commit(
      _data.copyWith(photos: _data.photos.where((p) => p.id != id).toList()),
      (b) => b.photos.delete(id),
      filesToDelete: [photo.storagePath],
    );
  }
}
