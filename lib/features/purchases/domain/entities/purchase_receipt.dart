final class PurchaseReceipt {
  const PurchaseReceipt({
    required this.id,
    required this.purchaseId,
    required this.receivedAt,
    required this.createdAt,
    this.reference,
    this.notes,
  });

  final String id;
  final String purchaseId;
  final DateTime receivedAt;
  final String? reference;
  final String? notes;
  final DateTime createdAt;
}
