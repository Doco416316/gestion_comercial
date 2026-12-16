
import '../../domain/errors/product_errors.dart';
import '../../domain/repositories/product_repository.dart';

class SetProductPrice {
  const SetProductPrice(this._repository);

  final ProductRepository _repository;

  Future<void> call({
    required String productId,
    required String currencyCode,
    required int amountMinorUnits,
  }) {
    if (amountMinorUnits < 0) {
      throw const InvalidProductPrice();
    }

    return _repository.setPrice(
      productId: productId,
      currencyCode: currencyCode.trim().toUpperCase(),
      amountMinorUnits: amountMinorUnits,
    );
  }
}
