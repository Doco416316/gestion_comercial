import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../domain/entities/customer.dart' as domain_entity;
import '../domain/errors/customer_errors.dart';
import '../domain/repositories/customer_repository.dart' as domain_repository;
import '../domain/value_objects/customer_draft.dart';
import '../domain/value_objects/customer_page.dart';
import '../domain/value_objects/customer_query.dart';
import 'mappers/customer_mapper.dart';

/// Adaptador local que implementa el puerto de dominio mediante Drift.
///
/// Se mantiene separado del repositorio histórico para permitir una
/// sustitución gradual de los consumidores actuales.
final class DriftCustomerRepository
    implements domain_repository.CustomerRepository {
  DriftCustomerRepository(this._database);

  final db.AppDatabase _database;

  static const Uuid _uuid = Uuid();

  @override
  Future<domain_entity.Customer> create(CustomerDraft draft) async {
    final id = _uuid.v4();

    try {
      await _database
          .into(_database.customers)
          .insert(CustomerMapper.toInsertCompanion(id: id, draft: draft));
    } catch (error, stackTrace) {
      _translateDatabaseError(error, stackTrace);
    }

    final created = await findById(id);
    if (created == null) {
      throw StateError('No se pudo recuperar el cliente recién creado.');
    }
    return created;
  }

  @override
  Future<domain_entity.Customer> update(String id, CustomerDraft draft) {
    return _database.transaction(() async {
      final existing = await _findDataById(id);
      if (existing == null) {
        throw const CustomerNotFound();
      }

      if (_matchesDraft(existing, draft)) {
        return CustomerMapper.fromDrift(existing);
      }

      try {
        await (_database.update(
          _database.customers,
        )..where((table) => table.id.equals(id))).write(
          CustomerMapper.toUpdateCompanion(
            draft: draft,
            updatedAt: DateTime.now(),
          ),
        );
      } catch (error, stackTrace) {
        _translateDatabaseError(error, stackTrace);
      }

      final updated = await _findDataById(id);
      if (updated == null) {
        throw const CustomerNotFound();
      }
      return CustomerMapper.fromDrift(updated);
    });
  }

  @override
  Future<domain_entity.Customer?> findById(String id) async {
    final data = await _findDataById(id);
    return data == null ? null : CustomerMapper.fromDrift(data);
  }

  @override
  Future<CustomerPage> getAll(CustomerQuery query) async {
    final statement = _database.select(_database.customers);

    if (!query.includeInactive) {
      statement.where((table) => table.isActive.equals(true));
    }

    if (query.customerType != null) {
      statement.where(
        (table) => table.customerType.equals(query.customerType!.value),
      );
    }

    statement.orderBy([
      (table) => OrderingTerm(expression: table.name, mode: OrderingMode.asc),
      (table) => OrderingTerm(expression: table.id, mode: OrderingMode.asc),
    ]);

    final rows = await statement.get();
    final List<domain_entity.Customer> customers = rows
        .map((row) => CustomerMapper.fromDrift(row))
        .toList(growable: false);

    final List<domain_entity.Customer> matching = query.searchText == null
        ? customers
        : customers
              .where((customer) {
                final needle = query.searchText!.toLowerCase();
                return _searchableFields(customer).any(
                  (field) => field?.toLowerCase().contains(needle) ?? false,
                );
              })
              .toList(growable: false);

    final start = (query.page - 1) * query.pageSize;
    final items = start >= matching.length
        ? <domain_entity.Customer>[]
        : matching.skip(start).take(query.pageSize).toList(growable: false);

    return CustomerPage(
      items: items,
      page: query.page,
      pageSize: query.pageSize,
      totalItems: matching.length,
    );
  }

  @override
  Future<domain_entity.Customer> setActive(String id, bool active) {
    return _database.transaction(() async {
      final existing = await _findDataById(id);
      if (existing == null) {
        throw const CustomerNotFound();
      }

      if (existing.isActive == active) {
        return CustomerMapper.fromDrift(existing);
      }

      await (_database.update(
        _database.customers,
      )..where((table) => table.id.equals(id))).write(
        db.CustomersCompanion(
          isActive: Value(active),
          updatedAt: Value(DateTime.now()),
        ),
      );

      final updated = await _findDataById(id);
      if (updated == null) {
        throw const CustomerNotFound();
      }
      return CustomerMapper.fromDrift(updated);
    });
  }

  /// Flujo transitorio para consumidores que aún necesitan reactividad.
  ///
  /// No forma parte del contrato de dominio; se retirará al desacoplar
  /// los providers y la presentación en la etapa correspondiente.
  Stream<List<domain_entity.Customer>> watchAll({
    bool includeInactive = false,
  }) {
    final statement = _database.select(_database.customers);

    if (!includeInactive) {
      statement.where((table) => table.isActive.equals(true));
    }

    statement.orderBy([
      (table) => OrderingTerm(expression: table.name, mode: OrderingMode.asc),
      (table) => OrderingTerm(expression: table.id, mode: OrderingMode.asc),
    ]);

    return statement.watch().map(
      (rows) => rows
          .map((row) => CustomerMapper.fromDrift(row))
          .toList(growable: false),
    );
  }

  Future<db.Customer?> _findDataById(String id) {
    return (_database.select(
      _database.customers,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
  }

  bool _matchesDraft(db.Customer existing, CustomerDraft draft) {
    return existing.customerType == draft.customerType.value &&
        existing.name == draft.name &&
        existing.commercialName == draft.commercialName &&
        existing.documentType == draft.documentType &&
        existing.documentNumber == draft.documentNumber &&
        existing.phone == draft.phone &&
        existing.email == draft.email &&
        existing.address == draft.address &&
        existing.municipality == draft.municipality &&
        existing.province == draft.province &&
        existing.country == draft.country &&
        existing.contactPerson == draft.contactPerson &&
        existing.notes == draft.notes;
  }

  Iterable<String?> _searchableFields(domain_entity.Customer customer) sync* {
    yield customer.name;
    yield customer.commercialName;
    yield customer.documentType;
    yield customer.documentNumber;
    yield customer.phone;
    yield customer.email;
  }

  Never _translateDatabaseError(Object error, StackTrace stackTrace) {
    final message = error.toString().toLowerCase();

    if (message.contains('unique_customer_document') ||
        message.contains(
          'customers.document_type, customers.document_number',
        )) {
      throw const DuplicateCustomerDocument();
    }

    Error.throwWithStackTrace(error, stackTrace);
  }
}
