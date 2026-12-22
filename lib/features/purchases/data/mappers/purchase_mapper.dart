import 'package:decimal/decimal.dart';
import 'package:gestion_comercial/core/database/app_database.dart' as db;

import '../../domain/entities/purchase.dart' as purchase_domain;
import '../../domain/entities/purchase_detail.dart' as detail_domain;
import '../../domain/enums/purchase_status.dart' as status;
import '../../domain/purchase_calculation_service.dart' as calculation;

final class PurchaseMapper {
  const PurchaseMapper._();

  static purchase_domain.Purchase fromDrift(db.Purchase row) {
    return purchase_domain.Purchase(
      id: row.id,
      supplierId: row.supplierId,
      documentNumber: row.documentNumber,
      purchaseDate: row.purchaseDate,
      currencyCode: row.currencyCode,
      exchangeRateToBaseSnapshot: row.exchangeRateToBaseSnapshot,
      subtotalMinorUnits: row.subtotalMinorUnits,
      discountMinorUnits: row.discountMinorUnits,
      taxMinorUnits: row.taxMinorUnits,
      totalMinorUnits: row.totalMinorUnits,
      notes: row.notes,
      status: status.PurchaseStatus.fromDatabase(row.status),
      confirmedAt: row.confirmedAt,
      cancelledAt: row.cancelledAt,
      cancellationReason: row.cancellationReason,
      createdAt: row.createdAt,
    );
  }

  static detail_domain.PurchaseDetail detailFromDrift(
    db.PurchaseDetail row,
  ) {
    return detail_domain.PurchaseDetail(
      id: row.id,
      purchaseId: row.purchaseId,
      productId: row.productId,
      skuSnapshot: row.skuSnapshot,
      productNameSnapshot: row.productNameSnapshot,
      unitSnapshot: row.unitSnapshot,
      quantityMilliUnits: row.quantityMilliUnits,
      unitCostMinorUnits: row.unitCostMinorUnits,
      discountMinorUnits: row.discountMinorUnits,
      discountType: _adjustmentTypeFromDatabase(row.discountType),
      discountRate: _decimalFromDatabase(row.discountRate),
      taxMinorUnits: row.taxMinorUnits,
      taxType: _adjustmentTypeFromDatabase(row.taxType),
      taxRate: _decimalFromDatabase(row.taxRate),
      totalMinorUnits: row.totalMinorUnits,
    );
  }

  static calculation.PurchaseAdjustmentType _adjustmentTypeFromDatabase(
    String value,
  ) {
    return switch (value) {
      'fixed' => calculation.PurchaseAdjustmentType.fixed,
      'percentage' => calculation.PurchaseAdjustmentType.percentage,
      _ => throw FormatException(
          'Tipo de ajuste de compra no reconocido: $value',
        ),
    };
  }

  static Decimal? _decimalFromDatabase(String? value) {
    if (value == null) {
      return null;
    }

    return Decimal.parse(value);
  }
}