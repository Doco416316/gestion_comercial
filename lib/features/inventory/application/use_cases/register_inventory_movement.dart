import '../../domain/enums/inventory_movement_type.dart';
import '../../domain/repositories/inventory_repository.dart';

class RegisterInventoryMovement {
  const RegisterInventoryMovement(this._repository);

  final InventoryRepository _repository;

  Future<String> call({
    required String productId,
    required InventoryMovementType movementType,
    required int quantityMilliUnits,
    required String reason,
    String? reference,
  }) {
    return _repository.registerMovement(
      productId: productId,
      movementType: movementType,
      quantityMilliUnits: quantityMilliUnits,
      reason: reason,
      reference: reference,
    );
  }
}
