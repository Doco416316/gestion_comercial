
import '../../domain/entities/product_price.dart';
import '../../domain/repositories/product_repository.dart';

class WatchProductPrices {
  const WatchProductPrices(this._repository);

  final ProductRepository _repository;

  Stream<List<ProductPrice>> call(String productId) {
    return _repository.watchPrices(productId);
  }
}
