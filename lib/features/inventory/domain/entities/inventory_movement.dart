import '../enums/inventory_movement_type.dart';

/// Movimiento de inventario independiente de la persistencia.
final class InventoryMovement {
  const InventoryMovement({
    required this.id,
    required this.productId,
    required this.movementType,
    required this.quantityMilliUnits,
    required this.reason,
    required this.createdAt,
    this.reference,
    this.correctionOfId,
  });

  final String id;
  final String productId;
  final InventoryMovementType movementType;
  final int quantityMilliUnits;
  final String reason;
  final String? reference;
  final DateTime createdAt;
  final String? correctionOfId;
}
