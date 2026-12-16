import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../application/use_cases/create_customer.dart';
import '../../application/use_cases/get_customer_by_id.dart';
import '../../application/use_cases/get_customers.dart';
import '../../application/use_cases/set_customer_active.dart';
import '../../application/use_cases/update_customer.dart';
import '../../data/drift_customer_repository.dart';
import '../../domain/entities/customer.dart' as domain;
import '../../domain/repositories/customer_repository.dart'
    as domain_repository;

// -----------------------------------------------------------------------------
// Acceso a clientes: dominio + casos de uso + adaptador Drift.
// -----------------------------------------------------------------------------

final driftCustomerRepositoryProvider = Provider<DriftCustomerRepository>((
  ref,
) {
  final database = ref.watch(appDatabaseProvider);
  return DriftCustomerRepository(database);
});

final customerDomainRepositoryProvider =
    Provider<domain_repository.CustomerRepository>((ref) {
      return ref.watch(driftCustomerRepositoryProvider);
    });

final createCustomerUseCaseProvider = Provider<CreateCustomer>((ref) {
  return CreateCustomer(ref.watch(customerDomainRepositoryProvider));
});

final updateCustomerUseCaseProvider = Provider<UpdateCustomer>((ref) {
  return UpdateCustomer(ref.watch(customerDomainRepositoryProvider));
});

final getCustomerByIdUseCaseProvider = Provider<GetCustomerById>((ref) {
  return GetCustomerById(ref.watch(customerDomainRepositoryProvider));
});

final getCustomersUseCaseProvider = Provider<GetCustomers>((ref) {
  return GetCustomers(ref.watch(customerDomainRepositoryProvider));
});

final setCustomerActiveUseCaseProvider = Provider<SetCustomerActive>((ref) {
  return SetCustomerActive(ref.watch(customerDomainRepositoryProvider));
});

/// Stream de clientes mediante el adaptador Drift.
/// El contrato de dominio sigue sin exponer watchAll.
final domainCustomersStreamProvider =
    StreamProvider.family<List<domain.Customer>, bool>((ref, includeInactive) {
      final repository = ref.watch(driftCustomerRepositoryProvider);
      return repository.watchAll(includeInactive: includeInactive);
    });
