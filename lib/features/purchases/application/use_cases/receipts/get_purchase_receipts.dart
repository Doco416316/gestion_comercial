import '../../../domain/entities/purchase_receipt.dart';
import '../../../domain/repositories/purchase_receipt_repository.dart';

final class GetPurchaseReceipts {
  const GetPurchaseReceipts(this._repository);

  final PurchaseReceiptRepository _repository;

  Future<List<PurchaseReceipt>> call(String purchaseId) {
    return _repository.getByPurchase(purchaseId);
  }
}
