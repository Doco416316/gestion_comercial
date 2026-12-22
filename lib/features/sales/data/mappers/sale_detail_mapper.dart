import '../../../../core/database/app_database.dart' as db;
import '../../domain/entities/sale_detail.dart' as domain;
import '../../domain/enums/sale_adjustment_type.dart';

/// Convierte filas de detalles de venta de Drift en entidades de dominio.
abstract final class SaleDetailMapper {
  static domain.SaleDetail fromDrift(db.SaleDetail row) {
    return domain.SaleDetail(
      id: row.id,
      saleId: row.saleId,
      productId: row.productId,
      skuSnapshot: row.skuSnapshot,
      productNameSnapshot: row.productNameSnapshot,
      unitSnapshot: row.unitSnapshot,
      quantityMilliUnits: row.quantityMilliUnits,
      unitPriceMinorUnits: row.unitPriceMinorUnits,
      discountMinorUnits: row.discountMinorUnits,
      discountType: _adjustmentTypeFromDrift(row.discountType),
      discountRate: row.discountRate,
      taxMinorUnits: row.taxMinorUnits,
      taxType: _adjustmentTypeFromDrift(row.taxType),
      taxRate: row.taxRate,
      totalMinorUnits: row.totalMinorUnits,
      inventoryMovementId: row.inventoryMovementId,
    );
  }

  static SaleAdjustmentType _adjustmentTypeFromDrift(String value) {
    return switch (value) {
      'fixed' => SaleAdjustmentType.fixed,
      'percentage' => SaleAdjustmentType.percentage,
      _ => throw FormatException(
          'Tipo de ajuste de venta desconocido: $value.',
        ),
    };
  }
}