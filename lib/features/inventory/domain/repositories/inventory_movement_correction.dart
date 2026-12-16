/// Puerto para compensar movimientos dentro de una transacción existente.
///
/// La implementación no debe iniciar, confirmar ni revertir la transacción.
/// La operación que lo invoque es responsable de controlar la atomicidad.
abstract interface class InventoryMovementCorrection {
  Future<String> correctMovementInTransaction({
    required String originalMovementId,
    required String reason,
    String? reference,
  });
}
