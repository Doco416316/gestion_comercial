import '../../domain/entities/customer.dart';
import '../../domain/repositories/customer_repository.dart';

/// Recupera un cliente por su identificador.
final class GetCustomerById {
  const GetCustomerById(this._repository);

  final CustomerRepository _repository;

  Future<Customer?> execute(String id) {
    return _repository.findById(id);
  }
}
