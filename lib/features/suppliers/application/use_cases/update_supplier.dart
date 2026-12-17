import '../../domain/entities/supplier.dart';
import '../../domain/repositories/supplier_repository.dart';
import '../../domain/value_objects/supplier_draft.dart';

final class UpdateSupplier {
  const UpdateSupplier(this._repository);

  final SupplierRepository _repository;

  Future<Supplier> execute(String id, SupplierDraft draft) {
    return _repository.update(id, draft);
  }
}
