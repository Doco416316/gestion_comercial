import '../../domain/entities/supplier.dart';
import '../../domain/repositories/supplier_repository.dart';

/// Busca proveedores según los criterios admitidos por el repositorio.
final class SearchSuppliers {
  const SearchSuppliers(this._repository);

  final SupplierRepository _repository;

  Future<List<Supplier>> execute(String query, {bool includeInactive = false}) {
    return _repository.search(query, includeInactive: includeInactive);
  }
}
