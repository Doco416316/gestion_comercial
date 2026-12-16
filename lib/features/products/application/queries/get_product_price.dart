
import '../../domain/entities/product_price.dart';
import '../../domain/repositories/product_repository.dart';

class GetProductPrice {
  const GetProductPrice(this._repository);

  final ProductRepository _repository;

  Future<ProductPrice?> call({
    required String productId,
    required String currencyCode,
  }) {
    return _repository.findPrice(
      productId: productId,
      currencyCode: currencyCode.trim().toUpperCase(),
    );
  }
}
