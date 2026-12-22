import '../../../domain/repositories/purchase_repository.dart';

final class CancelPurchase {
  const CancelPurchase(this._repository);

  final PurchaseRepository _repository;

  Future<void> call({
    required String purchaseId,
    required String reason,
  }) {
    return _repository.cancelPurchase(
      purchaseId: purchaseId,
      reason: reason,
    );
  }
}