import '../enums/sale_payment_type.dart';
import '../enums/sale_status.dart';

final class Sale {
  const Sale({
    required this.id,
    required this.saleDate,
    required this.currencyCode,
    required this.exchangeRateToBaseSnapshot,
    required this.subtotalMinorUnits,
    required this.discountMinorUnits,
    required this.taxMinorUnits,
    required this.totalMinorUnits,
    required this.paymentType,
    required this.status,
    required this.createdAt,
    this.customerId,
    this.documentNumber,
    this.confirmedAt,
    this.cancelledAt,
    this.cancellationReason,
    this.notes,
  });

  final String id;
  final String? customerId;
  final String? documentNumber;
  final DateTime saleDate;
  final String currencyCode;
  final String exchangeRateToBaseSnapshot;
  final int subtotalMinorUnits;
  final int discountMinorUnits;
  final int taxMinorUnits;
  final int totalMinorUnits;
  final SalePaymentType paymentType;
  final SaleStatus status;
  final DateTime? confirmedAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final String? notes;
  final DateTime createdAt;
}
