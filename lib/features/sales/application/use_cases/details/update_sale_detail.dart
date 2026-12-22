import '../../../domain/repositories/sales_repository.dart';
import '../../../../purchases/domain/purchase_calculation_service.dart';

class UpdateSaleDetail {
  const UpdateSaleDetail(this._repository);

  final SalesRepository _repository;

  Future<void> call({
    required String saleId,
    required String detailId,
    required String productId,
    required int quantityMilliUnits,
    required int unitPriceMinorUnits,
    PurchaseAdjustmentInput discount =
        const PurchaseAdjustmentInput.fixed(0),
    PurchaseAdjustmentInput tax =
        const PurchaseAdjustmentInput.fixed(0),
  }) {
    return _repository.updateDetail(
      saleId: saleId,
      detailId: detailId,
      productId: productId,
      quantityMilliUnits: quantityMilliUnits,
      unitPriceMinorUnits: unitPriceMinorUnits,
      discount: discount,
      tax: tax,
    );
  }
}