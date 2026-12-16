/// Error base para las reglas y operaciones del dominio Inventario.
sealed class InventoryException implements Exception {
  const InventoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class InvalidInventoryMovementType extends InventoryException {
  const InvalidInventoryMovementType()
    : super('El tipo de movimiento no es válido.');
}

final class InvalidInventoryQuantity extends InventoryException {
  const InvalidInventoryQuantity()
    : super('La cantidad debe ser mayor que cero.');
}

final class InvalidInventoryMovementReason extends InventoryException {
  const InvalidInventoryMovementReason()
    : super('El motivo del movimiento es obligatorio.');
}

final class InventoryProductUnavailable extends InventoryException {
  const InventoryProductUnavailable()
    : super('El producto no existe o está inactivo.');
}

final class InventoryTrackingNotEnabled extends InventoryException {
  const InventoryTrackingNotEnabled()
    : super('Este producto no tiene control de inventario.');
}

final class InsufficientInventoryStock extends InventoryException {
  const InsufficientInventoryStock()
    : super('No hay existencias suficientes.');
}

final class InventoryMovementNotFound extends InventoryException {
  const InventoryMovementNotFound()
    : super('El movimiento original no existe.');
}

final class InventoryCorrectionNotAllowed extends InventoryException {
  const InventoryCorrectionNotAllowed()
    : super('No se permite corregir un movimiento compensatorio.');
}

final class InventoryMovementAlreadyCorrected extends InventoryException {
  const InventoryMovementAlreadyCorrected()
    : super('Este movimiento ya tiene una corrección registrada.');
}

final class InventoryMovementTypeNotCorrectable extends InventoryException {
  const InventoryMovementTypeNotCorrectable()
    : super('No se puede corregir este tipo de movimiento.');
}

final class InsufficientStockForInventoryCorrection
    extends InventoryException {
  const InsufficientStockForInventoryCorrection()
    : super(
        'No se puede corregir: las existencias actuales '
        'son insuficientes para compensar el movimiento.',
      );
}