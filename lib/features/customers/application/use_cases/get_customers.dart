import '../../domain/repositories/customer_repository.dart';
import '../../domain/value_objects/customer_page.dart';
import '../../domain/value_objects/customer_query.dart';

/// Obtiene una página de clientes según los criterios del dominio.
final class GetCustomers {
  const GetCustomers(this._repository);

  final CustomerRepository _repository;

  Future<CustomerPage> execute(CustomerQuery query) {
    return _repository.getAll(query);
  }
}
