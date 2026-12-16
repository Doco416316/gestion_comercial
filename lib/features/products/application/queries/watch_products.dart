
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';

class WatchProducts {
  const WatchProducts(this._repository);

  final ProductRepository _repository;

  Stream<List<Product>> call({
    bool includeInactive = false,
  }) {
    return _repository.watchAll(
      includeInactive: includeInactive,
    );
  }
}
