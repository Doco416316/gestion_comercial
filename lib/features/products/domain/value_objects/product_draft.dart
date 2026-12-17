import '../errors/product_errors.dart';

class ProductDraft {
  ProductDraft({
    required String sku,
    required String name,
    String? description,
    String? category,
    String unit = 'unidad',
    this.trackInventory = true,
  }) : sku = sku.trim().toUpperCase(),
       name = name.trim(),
       description = _normalizeOptionalText(description),
       category = _normalizeOptionalText(category),
       unit = unit.trim() {
    validate();
  }

  final String sku;
  final String name;
  final String? description;
  final String? category;
  final String unit;
  final bool trackInventory;

  static String? _normalizeOptionalText(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  void validate() {
    if (sku.isEmpty || sku.length > 40) {
      throw const InvalidProductSku();
    }

    if (name.isEmpty || name.length > 120) {
      throw const InvalidProductName();
    }

    if (unit.isEmpty) {
      throw const InvalidProductUnit();
    }
  }
}
