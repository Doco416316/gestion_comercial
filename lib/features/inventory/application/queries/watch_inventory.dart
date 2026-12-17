import '../../domain/entities/inventory_stock.dart';
import '../../domain/repositories/inventory_repository.dart';

class WatchInventory {
  const WatchInventory(this._repository);

  final InventoryRepository _repository;

  Stream<List<InventoryStock>> call() {
    return _repository.watchInventory();
  }
}
