import '../../domain/entities/supplier.dart';
import '../../domain/repositories/supplier_repository.dart';
import '../../domain/value_objects/supplier_draft.dart';

/// Crea un proveedor mediante el puerto definido por el dominio.
final class CreateSupplier {
  const CreateSupplier(this._repository);

  final SupplierRepository _repository;

  Future<Supplier> execute(SupplierDraft draft) {
    return _repository.create(draft);
  }
}
