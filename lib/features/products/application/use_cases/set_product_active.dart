
import '../../domain/repositories/product_repository.dart';

class SetProductActive {
  const SetProductActive(this._repository);

  final ProductRepository _repository;

  Future<void> call({
    required String productId,
    required bool active,
  }) {
    return _repository.setActive(productId, active);
  }
}
