import '../../domain/entities/supplier.dart';
import '../../domain/repositories/supplier_repository.dart';

/// Recupera un proveedor por su identificador.
final class GetSupplierById {
  const GetSupplierById(this._repository);

  final SupplierRepository _repository;

  Future<Supplier?> execute(String id) {
    return _repository.findById(id);
  }
}
