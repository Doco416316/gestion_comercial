import '../../../domain/repositories/purchase_repository.dart';
import '../../../domain/value_objects/purchase_draft.dart';

final class UpdatePurchaseDraft {
  const UpdatePurchaseDraft(this._repository);

  final PurchaseRepository _repository;

  Future<void> call({
    required String purchaseId,
    required PurchaseDraft draft,
  }) {
    return _repository.updateDraftHeader(
      purchaseId: purchaseId,
      draft: draft,
    );
  }
}