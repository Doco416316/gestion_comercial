import '../enums/sale_adjustment_type.dart';

final class SaleDetail {
  const SaleDetail({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.skuSnapshot,
    required this.productNameSnapshot,
    required this.unitSnapshot,
    required this.quantityMilliUnits,
    required this.unitPriceMinorUnits,
    required this.discountMinorUnits,
    required this.discountType,
    required this.taxMinorUnits,
    required this.taxType,
    required this.totalMinorUnits,
    this.discountRate,
    this.taxRate,
    this.inventoryMovementId,
  });

  final String id;
  final String saleId;
  final String productId;
  final String skuSnapshot;
  final String productNameSnapshot;
  final String unitSnapshot;
  final int quantityMilliUnits;
  final int unitPriceMinorUnits;
  final int discountMinorUnits;
  final SaleAdjustmentType discountType;
  final String? discountRate;
  final int taxMinorUnits;
  final SaleAdjustmentType taxType;
  final String? taxRate;
  final int totalMinorUnits;
  final String? inventoryMovementId;
}
