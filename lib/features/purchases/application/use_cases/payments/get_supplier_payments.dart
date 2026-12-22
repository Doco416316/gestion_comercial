import '../../../domain/entities/supplier_payment.dart';
import '../../../domain/repositories/supplier_payment_repository.dart';

final class GetSupplierPayments {
  const GetSupplierPayments(this._repository);

  final SupplierPaymentRepository _repository;

  Future<List<SupplierPayment>> call(String purchaseId) {
    return _repository.getByPurchase(purchaseId);
  }
}
