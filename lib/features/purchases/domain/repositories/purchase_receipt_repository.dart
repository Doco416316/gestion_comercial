import '../entities/purchase_receipt.dart';
import '../entities/purchase_receipt_detail.dart';
import '../value_objects/purchase_receipt_line_input.dart';

abstract interface class PurchaseReceiptRepository {
  Future<String> createReceipt({
    required String purchaseId,
    required List<PurchaseReceiptLineInput> lines,
    DateTime? receivedAt,
    String? reference,
    String? notes,
  });

  Stream<List<PurchaseReceipt>> watchByPurchase(String purchaseId);

  Future<List<PurchaseReceipt>> getByPurchase(String purchaseId);

  Future<List<PurchaseReceiptDetail>> getReceiptDetails(
    String receiptId,
  );

  Future<Map<String, int>> getReceivedQuantities(String purchaseId);
}