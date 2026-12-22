import '../../../domain/repositories/purchase_repository.dart';
import '../../../domain/value_objects/purchase_detail_draft.dart';

final class AddPurchaseDetail {
  const AddPurchaseDetail(this._repository);

  final PurchaseRepository _repository;

  Future<String> call({
    required String purchaseId,
    required PurchaseDetailDraft draft,
  }) {
    return _repository.addDetail(
      purchaseId: purchaseId,
      draft: draft,
    );
  }
}