import '../../../domain/repositories/purchase_repository.dart';

final class DeletePurchaseDraft {
  const DeletePurchaseDraft(this._repository);

  final PurchaseRepository _repository;

  Future<void> call(String purchaseId) {
    return _repository.deleteDraft(purchaseId);
  }
}
