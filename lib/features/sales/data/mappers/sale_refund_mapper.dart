import '../../../../core/database/app_database.dart' as db;
import '../../domain/entities/sale_refund.dart' as domain;

/// Convierte filas de devoluciones de Drift en entidades de dominio.
abstract final class SaleRefundMapper {
  static domain.SaleRefund fromDrift(db.SaleRefund row) {
    return domain.SaleRefund(
      id: row.id,
      saleId: row.saleId,
      amountMinorUnits: row.amountMinorUnits,
      currencyCode: row.currencyCode,
      exchangeRateToBaseSnapshot: row.exchangeRateToBaseSnapshot,
      appliedAmountMinorUnits: row.appliedAmountMinorUnits,
      refundDate: row.refundDate,
      refundMethod: row.refundMethod,
      createdAt: row.createdAt,
      reference: row.reference,
      notes: row.notes,
    );
  }
}
