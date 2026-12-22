final class SupplierPayment {
  const SupplierPayment({
    required this.id,
    required this.purchaseId,
    required this.amountMinorUnits,
    required this.currencyCode,
    required this.exchangeRateToBaseSnapshot,
    required this.appliedAmountMinorUnits,
    required this.paymentDate,
    required this.paymentMethod,
    required this.createdAt,
    this.reference,
    this.notes,
  });

  final String id;
  final String purchaseId;
  final int amountMinorUnits;
  final String currencyCode;
  final String exchangeRateToBaseSnapshot;
  final int appliedAmountMinorUnits;
  final DateTime paymentDate;
  final String paymentMethod;
  final String? reference;
  final String? notes;
  final DateTime createdAt;
}
