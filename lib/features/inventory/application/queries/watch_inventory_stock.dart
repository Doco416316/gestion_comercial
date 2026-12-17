import '../../domain/repositories/inventory_repository.dart';

class WatchInventoryStock {
  const WatchInventoryStock(this._repository);

  final InventoryRepository _repository;

  Stream<int> call(String productId) {
    return _repository.watchStock(productId);
  }
}
