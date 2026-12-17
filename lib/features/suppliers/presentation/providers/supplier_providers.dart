import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../application/use_cases/create_supplier.dart';
import '../../application/use_cases/get_supplier_by_id.dart';
import '../../application/use_cases/search_suppliers.dart';
import '../../application/use_cases/set_supplier_active.dart';
import '../../application/use_cases/watch_suppliers.dart';
import '../../application/use_cases/update_supplier.dart';
import '../../data/drift_supplier_repository.dart';
import '../../data/supplier_repository.dart' as legacy;
import '../../domain/entities/supplier.dart' as domain;
import '../../domain/repositories/supplier_repository.dart'
    as domain_repository;

// -----------------------------------------------------------------------------
// Acceso a proveedores: dominio + casos de uso + adaptador Drift.
// -----------------------------------------------------------------------------

final driftSupplierRepositoryProvider = Provider<DriftSupplierRepository>((
  ref,
) {
  final database = ref.watch(appDatabaseProvider);
  return DriftSupplierRepository(database);
});

final supplierDomainRepositoryProvider =
    Provider<domain_repository.SupplierRepository>((ref) {
      return ref.watch(driftSupplierRepositoryProvider);
    });

final createSupplierUseCaseProvider = Provider<CreateSupplier>((ref) {
  return CreateSupplier(ref.watch(supplierDomainRepositoryProvider));
});

final updateSupplierUseCaseProvider = Provider<UpdateSupplier>((ref) {
  return UpdateSupplier(ref.watch(supplierDomainRepositoryProvider));
});

final getSupplierByIdUseCaseProvider = Provider<GetSupplierById>((ref) {
  return GetSupplierById(ref.watch(supplierDomainRepositoryProvider));
});

final searchSuppliersUseCaseProvider = Provider<SearchSuppliers>((ref) {
  return SearchSuppliers(ref.watch(supplierDomainRepositoryProvider));
});

final watchSuppliersUseCaseProvider = Provider<WatchSuppliers>((ref) {
  return WatchSuppliers(ref.watch(supplierDomainRepositoryProvider));
});

final setSupplierActiveUseCaseProvider = Provider<SetSupplierActive>((ref) {
  return SetSupplierActive(ref.watch(supplierDomainRepositoryProvider));
});

/// Stream de proveedores mediante el adaptador Drift.
final domainSuppliersStreamProvider =
    StreamProvider.family<List<domain.Supplier>, bool>((ref, includeInactive) {
      final repository = ref.watch(driftSupplierRepositoryProvider);
      return repository.watchAll(includeInactive: includeInactive);
    });

// -----------------------------------------------------------------------------
// Compatibilidad temporal con el repositorio anterior.
// No eliminar hasta migrar las pantallas y dependencias restantes.
// -----------------------------------------------------------------------------

final supplierRepositoryProvider = Provider<legacy.SupplierRepository>((ref) {
  return legacy.SupplierRepository(ref.watch(appDatabaseProvider));
});

final suppliersStreamProvider = StreamProvider.family<List<Supplier>, bool>((
  ref,
  includeInactive,
) {
  return ref
      .watch(supplierRepositoryProvider)
      .watchAll(includeInactive: includeInactive);
});
