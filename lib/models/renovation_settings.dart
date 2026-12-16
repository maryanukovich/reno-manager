/// Спосіб сортування ремонтних робіт.
enum TaskSort {
  deadline('За строком'),
  title('За назвою'),
  status('За статусом');

  const TaskSort(this.label);
  final String label;
}

/// Спосіб сортування витрат.
enum ExpenseSort {
  dateDesc('Спочатку нові'),
  dateAsc('Спочатку старі'),
  amountDesc('Спочатку більші'),
  amountAsc('Спочатку менші');

  const ExpenseSort(this.label);
  final String label;
}

/// Спосіб сортування матеріалів.
enum MaterialSort {
  name('За назвою'),
  totalDesc('За вартістю');

  const MaterialSort(this.label);
  final String label;
}

/// Налаштування користувача, що зберігаються на пристрої (SharedPreferences).
class RenovationSettings {
  const RenovationSettings({
    this.activeProjectId,
    this.taskSort = TaskSort.deadline,
    this.expenseSort = ExpenseSort.dateDesc,
    this.materialSort = MaterialSort.name,
  });

  final String? activeProjectId;
  final TaskSort taskSort;
  final ExpenseSort expenseSort;
  final MaterialSort materialSort;

  RenovationSettings copyWith({
    String? activeProjectId,
    bool clearActiveProject = false,
    TaskSort? taskSort,
    ExpenseSort? expenseSort,
    MaterialSort? materialSort,
  }) {
    return RenovationSettings(
      activeProjectId:
          clearActiveProject ? null : (activeProjectId ?? this.activeProjectId),
      taskSort: taskSort ?? this.taskSort,
      expenseSort: expenseSort ?? this.expenseSort,
      materialSort: materialSort ?? this.materialSort,
    );
  }
}
