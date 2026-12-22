import '../../../domain/entities/purchase.dart';
import '../../../domain/enums/purchase_status.dart';
import '../../../domain/repositories/purchase_repository.dart';

final class WatchPurchasesByStatus {
  const WatchPurchasesByStatus(this._repository);

  final PurchaseRepository _repository;

  Stream<List<Purchase>> call(PurchaseStatus status) {
    return _repository.watchByStatus(status);
  }
}
