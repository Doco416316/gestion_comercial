import '../../../domain/purchase_calculation_service.dart';
import '../../../domain/repositories/purchase_repository.dart';

final class RecalculatePurchaseDraft {
  const RecalculatePurchaseDraft(this._repository);

  final PurchaseRepository _repository;

  Future<PurchaseCalculationResult?> call(String purchaseId) {
    return _repository.recalculateDraft(purchaseId);
  }
}
