import '../../../domain/entities/purchase.dart';
import '../../../domain/repositories/purchase_repository.dart';

final class WatchPurchases {
  const WatchPurchases(this._repository);

  final PurchaseRepository _repository;

  Stream<List<Purchase>> call() => _repository.watchAll();
}
