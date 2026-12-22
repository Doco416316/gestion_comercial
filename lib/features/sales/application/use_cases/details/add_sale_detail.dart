import '../../../domain/repositories/sales_repository.dart';
import '../../../../purchases/domain/purchase_calculation_service.dart';

class AddSaleDetail {
  const AddSaleDetail(this._repository);

  final SalesRepository _repository;

  Future<String> call({
    required String saleId,
    required String productId,
    required int quantityMilliUnits,
    required int unitPriceMinorUnits,
    PurchaseAdjustmentInput discount =
        const PurchaseAdjustmentInput.fixed(0),
    PurchaseAdjustmentInput tax =
        const PurchaseAdjustmentInput.fixed(0),
  }) {
    return _repository.addDetail(
      saleId: saleId,
      productId: productId,
      quantityMilliUnits: quantityMilliUnits,
      unitPriceMinorUnits: unitPriceMinorUnits,
      discount: discount,
      tax: tax,
    );
  }
}