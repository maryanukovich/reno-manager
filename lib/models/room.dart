/// Приміщення в межах проєкту ремонту.
class Room {
  const Room({
    required this.id,
    required this.projectId,
    required this.name,
    required this.type,
    required this.area,
    required this.description,
  });

  final String id;
  final String projectId;
  final String name;
  final String type;

  /// Площа, м².
  final double area;
  final String description;

  Room copyWith({
    String? name,
    String? type,
    double? area,
    String? description,
  }) {
    return Room(
      id: id,
      projectId: projectId,
      name: name ?? this.name,
      type: type ?? this.type,
      area: area ?? this.area,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'name': name,
        'type': type,
        'area': area,
        'description': description,
      };

  factory Room.fromJson(Map<String, dynamic> json) => Room(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        area: (json['area'] as num).toDouble(),
        description: json['description'] as String,
      );
}
