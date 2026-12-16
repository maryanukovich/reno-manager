/// Проєкт ремонту.
class RepairProject {
  const RepairProject({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.startDate,
    required this.endDate,
    required this.budget,
  });

  final String id;
  final String name;
  final String description;
  final String address;
  final DateTime startDate;
  final DateTime endDate;
  final double budget;

  RepairProject copyWith({
    String? name,
    String? description,
    String? address,
    DateTime? startDate,
    DateTime? endDate,
    double? budget,
  }) {
    return RepairProject(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      address: address ?? this.address,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      budget: budget ?? this.budget,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'address': address,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'budget': budget,
      };

  factory RepairProject.fromJson(Map<String, dynamic> json) => RepairProject(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        address: json['address'] as String,
        startDate: DateTime.parse(json['startDate'] as String),
        endDate: DateTime.parse(json['endDate'] as String),
        budget: (json['budget'] as num).toDouble(),
      );
}
