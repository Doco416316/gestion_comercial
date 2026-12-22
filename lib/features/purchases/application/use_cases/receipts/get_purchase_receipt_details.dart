import '../../../domain/entities/purchase_receipt_detail.dart';
import '../../../domain/repositories/purchase_receipt_repository.dart';

final class GetPurchaseReceiptDetails {
  const GetPurchaseReceiptDetails(this._repository);

  final PurchaseReceiptRepository _repository;

  Future<List<PurchaseReceiptDetail>> call(String receiptId) {
    return _repository.getReceiptDetails(receiptId);
  }
}
