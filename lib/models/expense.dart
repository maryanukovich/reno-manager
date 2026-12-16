/// Витрата в межах проєкту.
class Expense {
  const Expense({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.category,
    required this.amount,
    required this.date,
    this.taskId,
  });

  final String id;
  final String projectId;
  final String title;
  final String description;
  final String category;
  final double amount;
  final DateTime date;

  /// Пов’язана ремонтна робота (необов’язково).
  final String? taskId;

  Expense copyWith({
    String? title,
    String? description,
    String? category,
    double? amount,
    DateTime? date,
    String? taskId,
    bool clearTask = false,
  }) {
    return Expense(
      id: id,
      projectId: projectId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      taskId: clearTask ? null : (taskId ?? this.taskId),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'title': title,
        'description': description,
        'category': category,
        'amount': amount,
        'date': date.toIso8601String(),
        'taskId': taskId,
      };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        category: json['category'] as String,
        amount: (json['amount'] as num).toDouble(),
        date: DateTime.parse(json['date'] as String),
        taskId: json['taskId'] as String?,
      );
}
