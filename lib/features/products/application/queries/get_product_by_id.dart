
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';

class GetProductById {
  const GetProductById(this._repository);

  final ProductRepository _repository;

  Future<Product?> call(String id) {
    return _repository.findById(id);
  }
}
