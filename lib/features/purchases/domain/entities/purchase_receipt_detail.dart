final class PurchaseReceiptDetail {
  const PurchaseReceiptDetail({
    required this.id,
    required this.receiptId,
    required this.purchaseDetailId,
    required this.quantityMilliUnits,
    this.inventoryMovementId,
  });

  final String id;
  final String receiptId;
  final String purchaseDetailId;
  final int quantityMilliUnits;
  final String? inventoryMovementId;
}
