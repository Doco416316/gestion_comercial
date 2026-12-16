
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';

class GetProductBySku {
  const GetProductBySku(this._repository);

  final ProductRepository _repository;

  Future<Product?> call(String sku) {
    return _repository.findBySku(sku);
  }
}
