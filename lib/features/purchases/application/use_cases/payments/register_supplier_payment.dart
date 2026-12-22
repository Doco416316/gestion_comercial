import '../../../domain/repositories/supplier_payment_repository.dart';
import '../../../domain/value_objects/supplier_payment_draft.dart';

final class RegisterSupplierPayment {
  const RegisterSupplierPayment(this._repository);

  final SupplierPaymentRepository _repository;

  Future<String> call(SupplierPaymentDraft draft) {
    return _repository.registerPayment(draft);
  }
}
