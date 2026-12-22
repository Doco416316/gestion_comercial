import '../errors/purchase_errors.dart';
import '../purchase_calculation_service.dart';

final class PurchaseDetailDraft {
  const PurchaseDetailDraft({
    required this.productId,
    required this.quantityMilliUnits,
    required this.unitCostMinorUnits,
    this.discount = const PurchaseAdjustmentInput.fixed(0),
    this.tax = const PurchaseAdjustmentInput.fixed(0),
  });

  final String productId;
  final int quantityMilliUnits;
  final int unitCostMinorUnits;
  final PurchaseAdjustmentInput discount;
  final PurchaseAdjustmentInput tax;

  void validate() {
    if (productId.trim().isEmpty) {
      throw const InvalidPurchaseDetail(
        'El identificador del producto es obligatorio.',
      );
    }

    if (quantityMilliUnits <= 0) {
      throw const InvalidPurchaseDetail(
        'La cantidad debe ser mayor que cero.',
      );
    }

    if (unitCostMinorUnits < 0) {
      throw const InvalidPurchaseDetail(
        'El costo unitario no puede ser negativo.',
      );
    }
  }
}