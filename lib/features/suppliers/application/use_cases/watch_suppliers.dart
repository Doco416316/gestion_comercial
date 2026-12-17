import '../../domain/entities/supplier.dart';
import '../../domain/repositories/supplier_repository.dart';

/// Observa los proveedores y sus cambios.
final class WatchSuppliers {
  const WatchSuppliers(this._repository);

  final SupplierRepository _repository;

  Stream<List<Supplier>> execute({bool includeInactive = false}) {
    return _repository.watchAll(includeInactive: includeInactive);
  }
}
