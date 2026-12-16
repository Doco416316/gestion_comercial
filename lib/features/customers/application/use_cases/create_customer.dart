import '../../domain/entities/customer.dart';
import '../../domain/repositories/customer_repository.dart';
import '../../domain/value_objects/customer_draft.dart';

/// Crea un cliente mediante el puerto definido por el dominio.
final class CreateCustomer {
  const CreateCustomer(this._repository);

  final CustomerRepository _repository;

  Future<Customer> execute(CustomerDraft draft) {
    return _repository.create(draft);
  }
}
