import 'package:gestion_comercial/core/database/app_database.dart' as db;

import '../../domain/entities/supplier_payment.dart' as payment_domain;

final class SupplierPaymentMapper {
  const SupplierPaymentMapper._();

  static payment_domain.SupplierPayment fromDrift(
    db.SupplierPayment row,
  ) {
    return payment_domain.SupplierPayment(
      id: row.id,
      purchaseId: row.purchaseId,
      amountMinorUnits: row.amountMinorUnits,
      currencyCode: row.currencyCode,
      exchangeRateToBaseSnapshot: row.exchangeRateToBaseSnapshot,
      appliedAmountMinorUnits: row.appliedAmountMinorUnits,
      paymentDate: row.paymentDate,
      paymentMethod: row.paymentMethod,
      reference: row.reference,
      notes: row.notes,
      createdAt: row.createdAt,
    );
  }
}