import 'package:shared_preferences/shared_preferences.dart';

import '../models/renovation_settings.dart';

/// Контракт сховища налаштувань інтерфейсу (активний проєкт, сортування).
/// Налаштування залишаються локальними (SharedPreferences, лаб. №5): це
/// особисті вподобання конкретного пристрою, їх немає сенсу синхронізувати.
abstract interface class SettingsRepository {
  Future<RenovationSettings> loadSettings(String uid);
  Future<void> saveSettings(String uid, RenovationSettings settings);
}

/// Реалізація на основі SharedPreferences (key–value).
class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  String _key(String uid, String name) => 'reno.$uid.$name';

  T _readEnum<T extends Enum>(String uid, String name, List<T> values, T fallback) {
    final stored = _prefs.getString(_key(uid, name));
    for (final value in values) {
      if (value.name == stored) return value;
    }
    return fallback;
  }

  @override
  Future<RenovationSettings> loadSettings(String uid) async {
    const defaults = RenovationSettings();
    return RenovationSettings(
      activeProjectId: _prefs.getString(_key(uid, 'activeProject')),
      taskSort: _readEnum(uid, 'taskSort', TaskSort.values, defaults.taskSort),
      expenseSort:
          _readEnum(uid, 'expenseSort', ExpenseSort.values, defaults.expenseSort),
      materialSort: _readEnum(
          uid, 'materialSort', MaterialSort.values, defaults.materialSort),
    );
  }

  @override
  Future<void> saveSettings(String uid, RenovationSettings settings) async {
    final activeId = settings.activeProjectId;
    if (activeId == null) {
      await _prefs.remove(_key(uid, 'activeProject'));
    } else {
      await _prefs.setString(_key(uid, 'activeProject'), activeId);
    }
    await _prefs.setString(_key(uid, 'taskSort'), settings.taskSort.name);
    await _prefs.setString(_key(uid, 'expenseSort'), settings.expenseSort.name);
    await _prefs.setString(_key(uid, 'materialSort'), settings.materialSort.name);
  }
}

/// Реалізація в пам’яті (тести).
class InMemorySettingsRepository implements SettingsRepository {
  final Map<String, RenovationSettings> _settings = {};

  @override
  Future<RenovationSettings> loadSettings(String uid) async =>
      _settings[uid] ?? const RenovationSettings();

  @override
  Future<void> saveSettings(String uid, RenovationSettings settings) async {
    _settings[uid] = settings;
  }
}
