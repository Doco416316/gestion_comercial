import '../../../domain/entities/purchase_detail.dart';
import '../../../domain/repositories/purchase_repository.dart';

final class WatchPurchaseDetails {
  const WatchPurchaseDetails(this._repository);

  final PurchaseRepository _repository;

  Stream<List<PurchaseDetail>> call(String purchaseId) {
    return _repository.watchDetails(purchaseId);
  }
}
