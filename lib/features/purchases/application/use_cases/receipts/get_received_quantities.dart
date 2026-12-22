import '../../../domain/repositories/purchase_receipt_repository.dart';

final class GetReceivedQuantities {
  const GetReceivedQuantities(this._repository);

  final PurchaseReceiptRepository _repository;

  Future<Map<String, int>> call(String purchaseId) {
    return _repository.getReceivedQuantities(purchaseId);
  }
}
