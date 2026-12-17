import '../../domain/repositories/inventory_repository.dart';

class GetInventoryStock {
  const GetInventoryStock(this._repository);

  final InventoryRepository _repository;

  Future<int> call(String productId) {
    return _repository.getStock(productId);
  }
}
