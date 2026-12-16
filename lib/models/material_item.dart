/// Будівельний матеріал.
class MaterialItem {
  const MaterialItem({
    required this.id,
    required this.projectId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.price,
  });

  final String id;
  final String projectId;
  final String name;
  final double quantity;
  final String unit;

  /// Ціна за одиницю, ₴.
  final double price;

  double get total => quantity * price;

  MaterialItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    double? price,
  }) {
    return MaterialItem(
      id: id,
      projectId: projectId,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      price: price ?? this.price,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'price': price,
      };

  factory MaterialItem.fromJson(Map<String, dynamic> json) => MaterialItem(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        name: json['name'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unit: json['unit'] as String,
        price: (json['price'] as num).toDouble(),
      );
}
