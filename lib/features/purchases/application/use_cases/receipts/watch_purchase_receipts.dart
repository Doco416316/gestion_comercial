import '../../../domain/entities/purchase_receipt.dart';
import '../../../domain/repositories/purchase_receipt_repository.dart';

final class WatchPurchaseReceipts {
  const WatchPurchaseReceipts(this._repository);

  final PurchaseReceiptRepository _repository;

  Stream<List<PurchaseReceipt>> call(String purchaseId) {
    return _repository.watchByPurchase(purchaseId);
  }
}
