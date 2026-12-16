import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../domain/entities/supplier.dart' as domain;
import '../domain/errors/supplier_errors.dart';
import '../domain/repositories/supplier_repository.dart' as domain_repository;
import '../domain/value_objects/supplier_draft.dart';
import 'mappers/supplier_mapper.dart';

/// Adaptador que implementa el repositorio de dominio mediante Drift.
final class DriftSupplierRepository
    implements domain_repository.SupplierRepository {
  DriftSupplierRepository(this._database);

  final db.AppDatabase _database;

  static const Uuid _uuid = Uuid();

  @override
  Future<domain.Supplier> create(SupplierDraft draft) async {
    final id = _uuid.v4();

    await _database
        .into(_database.suppliers)
        .insert(SupplierMapper.toInsertCompanion(id: id, draft: draft));

    final created = await findById(id);

    if (created == null) {
      throw StateError('No se pudo recuperar el proveedor recién creado.');
    }

    return created;
  }

  @override
  Future<domain.Supplier> update(String id, SupplierDraft draft) {
    return _database.transaction(() async {
      final existing = await _findDataById(id);

      if (existing == null) {
        throw const SupplierNotFound();
      }

      if (_matchesDraft(existing, draft)) {
        return SupplierMapper.fromDrift(existing);
      }

      await (_database.update(
        _database.suppliers,
      )..where((table) => table.id.equals(id))).write(
        SupplierMapper.toUpdateCompanion(
          draft: draft,
          updatedAt: DateTime.now(),
        ),
      );

      final updated = await _findDataById(id);

      if (updated == null) {
        throw const SupplierNotFound();
      }

      return SupplierMapper.fromDrift(updated);
    });
  }

  @override
  Future<domain.Supplier?> findById(String id) async {
    final data = await _findDataById(id);

    return data == null ? null : SupplierMapper.fromDrift(data);
  }

  @override
  Future<List<domain.Supplier>> search(
    String query, {
    bool includeInactive = false,
  }) async {
    final normalizedQuery = query.trim();

    if (normalizedQuery.isEmpty) {
      return [];
    }

    final statement = _database.select(_database.suppliers)
      ..where(
        (table) =>
            table.name.like('%$normalizedQuery%') |
            table.taxId.like('%$normalizedQuery%'),
      )
      ..orderBy([(table) => OrderingTerm.asc(table.name)]);

    if (!includeInactive) {
      statement.where((table) => table.isActive.equals(true));
    }

    final rows = await statement.get();

    return rows.map(SupplierMapper.fromDrift).toList(growable: false);
  }

  @override
  Future<domain.Supplier> setActive(String id, bool active) {
    return _database.transaction(() async {
      final existing = await _findDataById(id);

      if (existing == null) {
        throw const SupplierNotFound();
      }

      if (existing.isActive == active) {
        return SupplierMapper.fromDrift(existing);
      }

      await (_database.update(
        _database.suppliers,
      )..where((table) => table.id.equals(id))).write(
        db.SuppliersCompanion(
          isActive: Value(active),
          updatedAt: Value(DateTime.now()),
        ),
      );

      final updated = await _findDataById(id);

      if (updated == null) {
        throw const SupplierNotFound();
      }

      return SupplierMapper.fromDrift(updated);
    });
  }

  /// Flujo transitorio para mantener la reactividad de la presentación.
  @override
  Stream<List<domain.Supplier>> watchAll({bool includeInactive = false}) {
    final statement = _database.select(_database.suppliers);

    if (!includeInactive) {
      statement.where((table) => table.isActive.equals(true));
    }

    statement.orderBy([(table) => OrderingTerm.asc(table.name)]);

    return statement.watch().map(
      (rows) => rows.map(SupplierMapper.fromDrift).toList(growable: false),
    );
  }

  Future<db.Supplier?> _findDataById(String id) {
    return (_database.select(
      _database.suppliers,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
  }

  bool _matchesDraft(db.Supplier existing, SupplierDraft draft) {
    return existing.name == draft.name &&
        existing.taxId == draft.taxId &&
        existing.phone == draft.phone &&
        existing.email == draft.email &&
        existing.address == draft.address &&
        existing.notes == draft.notes;
  }
}
