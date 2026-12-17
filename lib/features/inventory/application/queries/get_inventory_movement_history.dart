import '../../domain/entities/inventory_movement.dart';
import '../../domain/repositories/inventory_repository.dart';

class GetInventoryMovementHistory {
  const GetInventoryMovementHistory(this._repository);

  final InventoryRepository _repository;

  Future<List<InventoryMovement>> call(String productId) {
    return _repository.getMovementHistory(productId);
  }
}
