import '../entities/customer.dart';
import '../value_objects/customer_draft.dart';
import '../value_objects/customer_page.dart';
import '../value_objects/customer_query.dart';

/// Puerto de acceso a clientes. No expone tipos de Drift ni de HTTP.
abstract interface class CustomerRepository {
  Future<Customer> create(CustomerDraft draft);

  Future<Customer> update(String id, CustomerDraft draft);

  Future<Customer?> findById(String id);

  Future<CustomerPage> getAll(CustomerQuery query);

  Future<Customer> setActive(String id, bool active);
}
