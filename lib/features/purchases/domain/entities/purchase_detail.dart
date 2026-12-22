import 'package:decimal/decimal.dart';

import '../purchase_calculation_service.dart';

final class PurchaseDetail {
  const PurchaseDetail({
    required this.id,
    required this.purchaseId,
    required this.productId,
    required this.skuSnapshot,
    required this.productNameSnapshot,
    required this.unitSnapshot,
    required this.quantityMilliUnits,
    required this.unitCostMinorUnits,
    required this.discountMinorUnits,
    required this.discountType,
    required this.taxMinorUnits,
    required this.taxType,
    required this.totalMinorUnits,
    this.discountRate,
    this.taxRate,
  });

  final String id;
  final String purchaseId;
  final String productId;
  final String skuSnapshot;
  final String productNameSnapshot;
  final String unitSnapshot;
  final int quantityMilliUnits;
  final int unitCostMinorUnits;
  final int discountMinorUnits;
  final PurchaseAdjustmentType discountType;
  final Decimal? discountRate;
  final int taxMinorUnits;
  final PurchaseAdjustmentType taxType;
  final Decimal? taxRate;
  final int totalMinorUnits;
}
