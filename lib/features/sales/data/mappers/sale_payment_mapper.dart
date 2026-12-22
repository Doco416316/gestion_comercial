import '../../../../core/database/app_database.dart' as db;
import '../../domain/entities/sale_payment.dart' as domain;

/// Convierte filas de pagos de Drift en entidades de dominio.
abstract final class SalePaymentMapper {
  static domain.SalePayment fromDrift(db.SalePayment row) {
    return domain.SalePayment(
      id: row.id,
      saleId: row.saleId,
      amountMinorUnits: row.amountMinorUnits,
      currencyCode: row.currencyCode,
      exchangeRateToBaseSnapshot: row.exchangeRateToBaseSnapshot,
      appliedAmountMinorUnits: row.appliedAmountMinorUnits,
      paymentDate: row.paymentDate,
      paymentMethod: row.paymentMethod,
      createdAt: row.createdAt,
      reference: row.reference,
      notes: row.notes,
    );
  }
}
