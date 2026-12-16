import 'package:drift/drift.dart' as drift;

import '../../../../core/database/app_database.dart' as db;
import '../../domain/entities/customer.dart' as domain;
import '../../domain/enums/customer_type.dart';
import '../../domain/value_objects/customer_draft.dart';

/// Convierte entre el modelo generado por Drift y la entidad de dominio.
abstract final class CustomerMapper {
  static domain.Customer fromDrift(db.Customer data) {
    return domain.Customer(
      id: data.id,
      customerType: CustomerType.fromValue(data.customerType),
      name: data.name,
      commercialName: data.commercialName,
      documentType: data.documentType,
      documentNumber: data.documentNumber,
      phone: data.phone,
      email: data.email,
      address: data.address,
      municipality: data.municipality,
      province: data.province,
      country: data.country,
      contactPerson: data.contactPerson,
      notes: data.notes,
      isActive: data.isActive,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
    );
  }

  static db.CustomersCompanion toInsertCompanion({
    required String id,
    required CustomerDraft draft,
  }) {
    return db.CustomersCompanion.insert(
      id: id,
      customerType: draft.customerType.value,
      name: draft.name,
      commercialName: _optional(draft.commercialName),
      documentType: _optional(draft.documentType),
      documentNumber: _optional(draft.documentNumber),
      phone: _optional(draft.phone),
      email: _optional(draft.email),
      address: _optional(draft.address),
      municipality: _optional(draft.municipality),
      province: _optional(draft.province),
      country: _optional(draft.country),
      contactPerson: _optional(draft.contactPerson),
      notes: _optional(draft.notes),
    );
  }

  static db.CustomersCompanion toUpdateCompanion({
    required CustomerDraft draft,
    required DateTime updatedAt,
  }) {
    return db.CustomersCompanion(
      customerType: drift.Value(draft.customerType.value),
      name: drift.Value(draft.name),
      commercialName: _optional(draft.commercialName),
      documentType: _optional(draft.documentType),
      documentNumber: _optional(draft.documentNumber),
      phone: _optional(draft.phone),
      email: _optional(draft.email),
      address: _optional(draft.address),
      municipality: _optional(draft.municipality),
      province: _optional(draft.province),
      country: _optional(draft.country),
      contactPerson: _optional(draft.contactPerson),
      notes: _optional(draft.notes),
      updatedAt: drift.Value(updatedAt),
    );
  }

  static drift.Value<String?> _optional(String? value) {
    return drift.Value(value);
  }
}
