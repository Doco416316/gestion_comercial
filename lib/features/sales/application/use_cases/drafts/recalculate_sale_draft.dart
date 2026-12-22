import '../../../domain/repositories/sales_repository.dart';
import '../../../../purchases/domain/purchase_calculation_service.dart';

class RecalculateSaleDraft {
  const RecalculateSaleDraft(this._repository);

  final SalesRepository _repository;

  Future<PurchaseCalculationResult?> call(String saleId) {
    return _repository.recalculateDraft(saleId);
  }
}
