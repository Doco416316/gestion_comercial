import '../../../domain/repositories/purchase_repository.dart';
import '../../../domain/value_objects/purchase_detail_draft.dart';

final class UpdatePurchaseDetail {
  const UpdatePurchaseDetail(this._repository);

  final PurchaseRepository _repository;

  Future<void> call({
    required String purchaseId,
    required String detailId,
    required PurchaseDetailDraft draft,
  }) {
    return _repository.updateDetail(
      purchaseId: purchaseId,
      detailId: detailId,
      draft: draft,
    );
  }
}
