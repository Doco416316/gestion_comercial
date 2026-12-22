import '../../../domain/entities/purchase_detail.dart';
import '../../../domain/repositories/purchase_repository.dart';

final class GetPurchaseDetails {
  const GetPurchaseDetails(this._repository);

  final PurchaseRepository _repository;

  Future<List<PurchaseDetail>> call(String purchaseId) {
    return _repository.getDetails(purchaseId);
  }
}
