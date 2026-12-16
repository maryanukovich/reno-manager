import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/data/settings_repository.dart';
import 'package:reno_manager/models/renovation_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('порожнє сховище повертає налаштування за замовчуванням', () async {
    final repo = LocalSettingsRepository(await SharedPreferences.getInstance());
    final settings = await repo.loadSettings('u1');
    expect(settings.activeProjectId, isNull);
    expect(settings.taskSort, TaskSort.deadline);
    expect(settings.expenseSort, ExpenseSort.dateDesc);
  });

  test('налаштування зберігаються та відновлюються після «перезапуску»',
      () async {
    final repo = LocalSettingsRepository(await SharedPreferences.getInstance());
    await repo.saveSettings(
      'u1',
      const RenovationSettings(
        activeProjectId: 'p2',
        taskSort: TaskSort.title,
        expenseSort: ExpenseSort.amountAsc,
        materialSort: MaterialSort.totalDesc,
      ),
    );
    final again = LocalSettingsRepository(await SharedPreferences.getInstance());
    final loaded = await again.loadSettings('u1');
    expect(loaded.activeProjectId, 'p2');
    expect(loaded.taskSort, TaskSort.title);
    expect(loaded.expenseSort, ExpenseSort.amountAsc);
    expect(loaded.materialSort, MaterialSort.totalDesc);
  });

  test('налаштування користувачів ізольовані за uid', () async {
    final repo = LocalSettingsRepository(await SharedPreferences.getInstance());
    await repo.saveSettings(
      'u1',
      const RenovationSettings(taskSort: TaskSort.status),
    );
    expect((await repo.loadSettings('u2')).taskSort, TaskSort.deadline);
  });

  test('невідоме значення сортування замінюється значенням за замовчуванням',
      () async {
    SharedPreferences.setMockInitialValues({'reno.u1.taskSort': 'unknown'});
    final repo = LocalSettingsRepository(await SharedPreferences.getInstance());
    expect((await repo.loadSettings('u1')).taskSort, TaskSort.deadline);
  });

  test('скидання вибраного проєкту видаляє ключ', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalSettingsRepository(prefs);
    await repo.saveSettings('u1', const RenovationSettings(activeProjectId: 'p1'));
    expect(prefs.getString('reno.u1.activeProject'), 'p1');
    await repo.saveSettings('u1', const RenovationSettings());
    expect(prefs.containsKey('reno.u1.activeProject'), isFalse);
  });
}
