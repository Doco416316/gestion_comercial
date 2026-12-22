import '../../../domain/repositories/supplier_payment_repository.dart';

final class GetOutstandingBalance {
  const GetOutstandingBalance(this._repository);

  final SupplierPaymentRepository _repository;

  Future<int> call(String purchaseId) {
    return _repository.getOutstandingBalance(purchaseId);
  }
}
