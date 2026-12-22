import '../../../domain/entities/purchase.dart';
import '../../../domain/repositories/purchase_repository.dart';

final class GetPurchase {
  const GetPurchase(this._repository);

  final PurchaseRepository _repository;

  Future<Purchase?> call(String purchaseId) {
    return _repository.findById(purchaseId);
  }
}
