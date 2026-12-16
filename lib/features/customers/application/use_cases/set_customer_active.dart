import '../../domain/entities/customer.dart';
import '../../domain/repositories/customer_repository.dart';

/// Activa o desactiva un cliente sin eliminar su historial.
final class SetCustomerActive {
  const SetCustomerActive(this._repository);

  final CustomerRepository _repository;

  Future<Customer> execute(String id, {required bool active}) {
    return _repository.setActive(id, active);
  }
}
