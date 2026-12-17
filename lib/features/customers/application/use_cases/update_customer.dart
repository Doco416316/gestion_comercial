import '../../domain/entities/customer.dart';
import '../../domain/repositories/customer_repository.dart';
import '../../domain/value_objects/customer_draft.dart';

/// Actualiza los datos editables de un cliente existente.
final class UpdateCustomer {
  const UpdateCustomer(this._repository);

  final CustomerRepository _repository;

  Future<Customer> execute(String id, CustomerDraft draft) {
    return _repository.update(id, draft);
  }
}
