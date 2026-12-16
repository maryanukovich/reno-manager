/// Статус виконання ремонтної роботи.
enum TaskStatus {
  planned('Заплановано'),
  inProgress('У процесі'),
  done('Виконано');

  const TaskStatus(this.label);

  final String label;
}

/// Ремонтна робота, прив’язана до приміщення та етапу ремонту.
class RepairTask {
  const RepairTask({
    required this.id,
    required this.projectId,
    required this.roomId,
    required this.title,
    required this.description,
    required this.stage,
    required this.startDate,
    required this.endDate,
    required this.status,
  });

  final String id;
  final String projectId;
  final String roomId;
  final String title;
  final String description;
  final String stage;
  final DateTime startDate;
  final DateTime endDate;
  final TaskStatus status;

  RepairTask copyWith({
    String? roomId,
    String? title,
    String? description,
    String? stage,
    DateTime? startDate,
    DateTime? endDate,
    TaskStatus? status,
  }) {
    return RepairTask(
      id: id,
      projectId: projectId,
      roomId: roomId ?? this.roomId,
      title: title ?? this.title,
      description: description ?? this.description,
      stage: stage ?? this.stage,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'roomId': roomId,
        'title': title,
        'description': description,
        'stage': stage,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'status': status.name,
      };

  factory RepairTask.fromJson(Map<String, dynamic> json) => RepairTask(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        roomId: json['roomId'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        stage: json['stage'] as String,
        startDate: DateTime.parse(json['startDate'] as String),
        endDate: DateTime.parse(json['endDate'] as String),
        status: TaskStatus.values.byName(json['status'] as String),
      );
}
