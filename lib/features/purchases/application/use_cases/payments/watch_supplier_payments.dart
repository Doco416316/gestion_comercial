import '../../../domain/entities/supplier_payment.dart';
import '../../../domain/repositories/supplier_payment_repository.dart';

final class WatchSupplierPayments {
  const WatchSupplierPayments(this._repository);

  final SupplierPaymentRepository _repository;

  Stream<List<SupplierPayment>> call(String purchaseId) {
    return _repository.watchByPurchase(purchaseId);
  }
}
