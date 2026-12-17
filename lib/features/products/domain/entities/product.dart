class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.description,
    required this.category,
    required this.unit,
    required this.trackInventory,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String sku;
  final String name;
  final String? description;
  final String? category;
  final String unit;
  final bool trackInventory;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
}
