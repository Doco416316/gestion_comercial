import '../../../domain/repositories/purchase_repository.dart';

final class ConfirmPurchase {
  const ConfirmPurchase(this._repository);

  final PurchaseRepository _repository;

  Future<void> call(String purchaseId) {
    return _repository.confirmPurchase(purchaseId);
  }
}
