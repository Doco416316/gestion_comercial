final class SaleRefund {
  const SaleRefund({
    required this.id,
    required this.saleId,
    required this.amountMinorUnits,
    required this.currencyCode,
    required this.exchangeRateToBaseSnapshot,
    required this.appliedAmountMinorUnits,
    required this.refundDate,
    required this.refundMethod,
    required this.createdAt,
    this.reference,
    this.notes,
  });

  final String id;
  final String saleId;
  final int amountMinorUnits;
  final String currencyCode;
  final String exchangeRateToBaseSnapshot;
  final int appliedAmountMinorUnits;
  final DateTime refundDate;
  final String refundMethod;
  final String? reference;
  final String? notes;
  final DateTime createdAt;
}
