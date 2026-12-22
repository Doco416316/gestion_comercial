import '../../../domain/repositories/purchase_repository.dart';
import '../../../domain/value_objects/purchase_draft.dart';

final class CreatePurchaseDraft {
  const CreatePurchaseDraft(this._repository);

  final PurchaseRepository _repository;

  Future<String> call(PurchaseDraft draft) {
    return _repository.createDraft(draft);
  }
}
