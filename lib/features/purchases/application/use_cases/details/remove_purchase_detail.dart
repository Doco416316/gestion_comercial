import '../../../domain/repositories/purchase_repository.dart';

final class RemovePurchaseDetail {
  const RemovePurchaseDetail(this._repository);

  final PurchaseRepository _repository;

  Future<void> call({
    required String purchaseId,
    required String detailId,
  }) {
    return _repository.removeDetail(
      purchaseId: purchaseId,
      detailId: detailId,
    );
  }
}