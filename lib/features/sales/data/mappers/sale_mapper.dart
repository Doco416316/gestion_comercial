import '../../../../core/database/app_database.dart' as db;
import '../../domain/entities/sale.dart' as domain;
import '../../domain/enums/sale_payment_type.dart';
import '../../domain/enums/sale_status.dart';

/// Convierte filas de ventas de Drift en entidades de dominio.
abstract final class SaleMapper {
  static domain.Sale fromDrift(db.Sale row) {
    return domain.Sale(
      id: row.id,
      customerId: row.customerId,
      documentNumber: row.documentNumber,
      saleDate: row.saleDate,
      currencyCode: row.currencyCode,
      exchangeRateToBaseSnapshot: row.exchangeRateToBaseSnapshot,
      subtotalMinorUnits: row.subtotalMinorUnits,
      discountMinorUnits: row.discountMinorUnits,
      taxMinorUnits: row.taxMinorUnits,
      totalMinorUnits: row.totalMinorUnits,
      paymentType: _paymentTypeFromDrift(row.paymentType),
      status: _statusFromDrift(row.status),
      confirmedAt: row.confirmedAt,
      cancelledAt: row.cancelledAt,
      cancellationReason: row.cancellationReason,
      notes: row.notes,
      createdAt: row.createdAt,
    );
  }

  static SalePaymentType _paymentTypeFromDrift(String value) {
    return switch (value) {
      'cash' => SalePaymentType.cash,
      'credit' => SalePaymentType.credit,
      _ => throw FormatException(
          'Tipo de pago de venta desconocido: $value.',
        ),
    };
  }

  static SaleStatus _statusFromDrift(String value) {
    return switch (value) {
      'draft' => SaleStatus.draft,
      'confirmed' => SaleStatus.confirmed,
      'cancelled' => SaleStatus.cancelled,
      _ => throw FormatException(
          'Estado de venta desconocido: $value.',
        ),
    };
  }
}