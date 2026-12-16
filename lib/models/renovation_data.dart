import 'expense.dart';
import 'material_item.dart';
import 'photo.dart';
import 'repair_project.dart';
import 'repair_task.dart';
import 'room.dart';

/// Усі дані користувача RenoManager (незмінний знімок для збереження).
class RenovationData {
  const RenovationData({
    this.projects = const [],
    this.rooms = const [],
    this.tasks = const [],
    this.expenses = const [],
    this.materials = const [],
    this.photos = const [],
  });

  static const RenovationData empty = RenovationData();

  final List<RepairProject> projects;
  final List<Room> rooms;
  final List<RepairTask> tasks;
  final List<Expense> expenses;
  final List<MaterialItem> materials;
  final List<Photo> photos;

  RenovationData copyWith({
    List<RepairProject>? projects,
    List<Room>? rooms,
    List<RepairTask>? tasks,
    List<Expense>? expenses,
    List<MaterialItem>? materials,
    List<Photo>? photos,
  }) {
    return RenovationData(
      projects: projects ?? this.projects,
      rooms: rooms ?? this.rooms,
      tasks: tasks ?? this.tasks,
      expenses: expenses ?? this.expenses,
      materials: materials ?? this.materials,
      photos: photos ?? this.photos,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': 2,
        'projects': projects.map((e) => e.toJson()).toList(),
        'rooms': rooms.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'materials': materials.map((e) => e.toJson()).toList(),
        'photos': photos.map((e) => e.toJson()).toList(),
      };

  factory RenovationData.fromJson(Map<String, dynamic> json) {
    List<T> read<T>(String key, T Function(Map<String, dynamic>) parse) {
      final raw = json[key] as List<dynamic>? ?? const [];
      return raw.map((e) => parse(e as Map<String, dynamic>)).toList();
    }

    return RenovationData(
      projects: read('projects', RepairProject.fromJson),
      rooms: read('rooms', Room.fromJson),
      tasks: read('tasks', RepairTask.fromJson),
      expenses: read('expenses', Expense.fromJson),
      materials: read('materials', MaterialItem.fromJson),
      photos: read('photos', Photo.fromJson),
    );
  }
}
