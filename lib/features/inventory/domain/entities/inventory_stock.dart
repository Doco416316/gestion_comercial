import '../../../products/domain/entities/product.dart';

/// Existencia actual de un producto con control de inventario.
final class InventoryStock {
  const InventoryStock({
    required this.product,
    required this.quantityMilliUnits,
  });

  final Product product;
  final int quantityMilliUnits;
}
