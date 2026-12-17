import '../entities/supplier.dart';
import '../value_objects/supplier_draft.dart';

/// Puerto de acceso a proveedores.
///
/// No expone tipos de Drift, Flutter ni de infraestructura.
abstract interface class SupplierRepository {
  Future<Supplier> create(SupplierDraft draft);

  Future<Supplier> update(String id, SupplierDraft draft);

  Future<Supplier?> findById(String id);

  Stream<List<Supplier>> watchAll({bool includeInactive = false});

  Future<List<Supplier>> search(String query, {bool includeInactive = false});

  Future<Supplier> setActive(String id, bool active);
}
