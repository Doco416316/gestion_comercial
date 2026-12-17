import '../../domain/repositories/inventory_repository.dart';

class CorrectInventoryMovement {
  const CorrectInventoryMovement(this._repository);

  final InventoryRepository _repository;

  Future<String> call({
    required String originalMovementId,
    required String reason,
    String? reference,
  }) {
    return _repository.correctMovement(
      originalMovementId: originalMovementId,
      reason: reason,
      reference: reference,
    );
  }
}
