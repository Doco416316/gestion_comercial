import '../../../domain/repositories/purchase_receipt_repository.dart';
import '../../../domain/value_objects/purchase_receipt_line_input.dart';

final class CreatePurchaseReceipt {
  const CreatePurchaseReceipt(this._repository);

  final PurchaseReceiptRepository _repository;

  Future<String> call({
    required String purchaseId,
    required List<PurchaseReceiptLineInput> lines,
    DateTime? receivedAt,
    String? reference,
    String? notes,
  }) {
    return _repository.createReceipt(
      purchaseId: purchaseId,
      lines: lines,
      receivedAt: receivedAt,
      reference: reference,
      notes: notes,
    );
  }
}
