import '../errors/purchase_errors.dart';

final class PurchaseReceiptLineInput {
  const PurchaseReceiptLineInput({
    required this.purchaseDetailId,
    required this.quantityMilliUnits,
  });

  final String purchaseDetailId;
  final int quantityMilliUnits;

  void validate() {
    if (purchaseDetailId.trim().isEmpty) {
      throw const InvalidPurchaseReceipt(
        'El identificador del detalle de compra es obligatorio.',
      );
    }

    if (quantityMilliUnits <= 0) {
      throw const InvalidPurchaseReceipt(
        'La cantidad recibida debe ser mayor que cero.',
      );
    }
  }
}
