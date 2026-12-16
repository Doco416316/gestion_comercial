import '../../../products/domain/entities/product.dart';
import 'inventory_movement.dart';

/// Movimiento acompañado de la información del producto asociado.
final class InventoryMovementEntry {
  const InventoryMovementEntry({
    required this.movement,
    required this.product,
  });

  final InventoryMovement movement;
  final Product product;
}