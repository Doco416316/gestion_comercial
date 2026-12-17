import '../../domain/entities/supplier.dart';
import '../../domain/repositories/supplier_repository.dart';

/// Activa o desactiva un proveedor sin eliminar su información.
final class SetSupplierActive {
  const SetSupplierActive(this._repository);

  final SupplierRepository _repository;

  Future<Supplier> execute(String id, {required bool active}) {
    return _repository.setActive(id, active);
  }
}
