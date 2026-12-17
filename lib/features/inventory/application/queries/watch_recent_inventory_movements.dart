import '../../domain/entities/inventory_movement_entry.dart';
import '../../domain/repositories/inventory_repository.dart';

class WatchRecentInventoryMovements {
  const WatchRecentInventoryMovements(this._repository);

  final InventoryRepository _repository;

  Stream<List<InventoryMovementEntry>> call({int limit = 100}) {
    return _repository.watchRecentMovements(limit: limit);
  }
}
