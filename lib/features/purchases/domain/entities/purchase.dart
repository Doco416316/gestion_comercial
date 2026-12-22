import '../enums/purchase_status.dart';

final class Purchase {
  const Purchase({
    required this.id,
    required this.supplierId,
    required this.purchaseDate,
    required this.currencyCode,
    required this.exchangeRateToBaseSnapshot,
    required this.subtotalMinorUnits,
    required this.discountMinorUnits,
    required this.taxMinorUnits,
    required this.totalMinorUnits,
    required this.status,
    required this.createdAt,
    this.documentNumber,
    this.notes,
    this.confirmedAt,
    this.cancelledAt,
    this.cancellationReason,
  });

  final String id;
  final String supplierId;
  final String? documentNumber;
  final DateTime purchaseDate;
  final String currencyCode;
  final String exchangeRateToBaseSnapshot;
  final int subtotalMinorUnits;
  final int discountMinorUnits;
  final int taxMinorUnits;
  final int totalMinorUnits;
  final String? notes;
  final PurchaseStatus status;
  final DateTime? confirmedAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final DateTime createdAt;
}
