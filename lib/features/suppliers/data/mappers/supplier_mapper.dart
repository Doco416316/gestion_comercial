import 'package:drift/drift.dart' as drift;

import '../../../../core/database/app_database.dart' as db;
import '../../domain/entities/supplier.dart' as domain;
import '../../domain/value_objects/supplier_draft.dart';

/// Convierte entre el modelo generado por Drift y la entidad de dominio.
abstract final class SupplierMapper {
  static domain.Supplier fromDrift(db.Supplier data) {
    return domain.Supplier(
      id: data.id,
      name: data.name,
      taxId: data.taxId,
      phone: data.phone,
      email: data.email,
      address: data.address,
      notes: data.notes,
      isActive: data.isActive,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
    );
  }

  static db.SuppliersCompanion toInsertCompanion({
    required String id,
    required SupplierDraft draft,
  }) {
    return db.SuppliersCompanion.insert(
      id: id,
      name: draft.name,
      taxId: _optional(draft.taxId),
      phone: _optional(draft.phone),
      email: _optional(draft.email),
      address: _optional(draft.address),
      notes: _optional(draft.notes),
    );
  }

  static db.SuppliersCompanion toUpdateCompanion({
    required SupplierDraft draft,
    required DateTime updatedAt,
  }) {
    return db.SuppliersCompanion(
      name: drift.Value(draft.name),
      taxId: _optional(draft.taxId),
      phone: _optional(draft.phone),
      email: _optional(draft.email),
      address: _optional(draft.address),
      notes: _optional(draft.notes),
      updatedAt: drift.Value(updatedAt),
    );
  }

  static drift.Value<String?> _optional(String? value) {
    return drift.Value(value);
  }
}
