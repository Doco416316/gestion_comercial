import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/suppliers/application/use_cases/create_supplier.dart';
import 'package:gestion_comercial/features/suppliers/application/use_cases/get_supplier_by_id.dart';
import 'package:gestion_comercial/features/suppliers/application/use_cases/search_suppliers.dart';
import 'package:gestion_comercial/features/suppliers/application/use_cases/set_supplier_active.dart';
import 'package:gestion_comercial/features/suppliers/application/use_cases/update_supplier.dart';
import 'package:gestion_comercial/features/suppliers/application/use_cases/watch_suppliers.dart';
import 'package:gestion_comercial/features/suppliers/domain/entities/supplier.dart';
import 'package:gestion_comercial/features/suppliers/domain/repositories/supplier_repository.dart';
import 'package:gestion_comercial/features/suppliers/domain/value_objects/supplier_draft.dart';

void main() {
  late FakeSupplierRepository repository;
  late SupplierDraft draft;

  setUp(() {
    repository = FakeSupplierRepository();
    draft = SupplierDraft(name: 'Proveedor de prueba');
  });

  group('CreateSupplier', () {
    test('delegates creation to the repository', () async {
      final useCase = CreateSupplier(repository);

      final result = await useCase.execute(draft);

      expect(repository.createCalls, 1);
      expect(repository.lastCreatedDraft, same(draft));
      expect(result.name, 'Proveedor de prueba');
    });
  });

  group('UpdateSupplier', () {
    test('delegates update to the repository', () async {
      final useCase = UpdateSupplier(repository);

      final result = await useCase.execute('supplier-1', draft);

      expect(repository.updateCalls, 1);
      expect(repository.lastUpdatedId, 'supplier-1');
      expect(repository.lastUpdatedDraft, same(draft));
      expect(result.id, 'supplier-1');
    });
  });

  group('GetSupplierById', () {
    test('returns the supplier found by the repository', () async {
      final useCase = GetSupplierById(repository);

      final result = await useCase.execute('supplier-1');

      expect(repository.lastFindById, 'supplier-1');
      expect(result, isNotNull);
      expect(result!.id, 'supplier-1');
    });

    test('returns null when the supplier does not exist', () async {
      repository.supplierToReturn = null;
      final useCase = GetSupplierById(repository);

      final result = await useCase.execute('missing');

      expect(repository.lastFindById, 'missing');
      expect(result, isNull);
    });
  });

  group('SearchSuppliers', () {
    test('preserves the query and includeInactive parameter', () async {
      final useCase = SearchSuppliers(repository);

      await useCase.execute(
        'Distribuidora',
        includeInactive: true,
      );

      expect(repository.lastSearchQuery, 'Distribuidora');
      expect(repository.lastSearchIncludeInactive, isTrue);
    });
  });

  group('WatchSuppliers', () {
    test('preserves the includeInactive parameter', () async {
      final useCase = WatchSuppliers(repository);

      final result = await useCase
          .execute(includeInactive: true)
          .first;

      expect(repository.lastWatchIncludeInactive, isTrue);
      expect(result, isEmpty);
    });
  });

  group('SetSupplierActive', () {
    test('delegates activation to the repository', () async {
      final useCase = SetSupplierActive(repository);

      final result = await useCase.execute(
        'supplier-1',
        active: false,
      );

      expect(repository.setActiveCalls, 1);
      expect(repository.lastSetActiveId, 'supplier-1');
      expect(repository.lastSetActiveValue, isFalse);
      expect(result.id, 'supplier-1');
    });
  });
}

class FakeSupplierRepository implements SupplierRepository {
  int createCalls = 0;
  int updateCalls = 0;
  int setActiveCalls = 0;

  SupplierDraft? lastCreatedDraft;
  SupplierDraft? lastUpdatedDraft;
  String? lastUpdatedId;
  String? lastFindById;
  String? lastSearchQuery;
  bool? lastSearchIncludeInactive;
  bool? lastWatchIncludeInactive;
  String? lastSetActiveId;
  bool? lastSetActiveValue;

  Supplier? supplierToReturn = _supplier();

  @override
  Future<Supplier> create(SupplierDraft draft) async {
    createCalls++;
    lastCreatedDraft = draft;
    return _supplier(name: draft.name);
  }

  @override
  Future<Supplier> update(String id, SupplierDraft draft) async {
    updateCalls++;
    lastUpdatedId = id;
    lastUpdatedDraft = draft;
    return _supplier(id: id, name: draft.name);
  }

  @override
  Future<Supplier?> findById(String id) async {
    lastFindById = id;
    return supplierToReturn;
  }

  @override
  Stream<List<Supplier>> watchAll({
    bool includeInactive = false,
  }) {
    lastWatchIncludeInactive = includeInactive;
    return Stream.value([]);
  }

  @override
  Future<List<Supplier>> search(
    String query, {
    bool includeInactive = false,
  }) async {
    lastSearchQuery = query;
    lastSearchIncludeInactive = includeInactive;
    return [];
  }

  @override
  Future<Supplier> setActive(String id, bool active) async {
    setActiveCalls++;
    lastSetActiveId = id;
    lastSetActiveValue = active;
    return _supplier(id: id, isActive: active);
  }
}

Supplier _supplier({
  String id = 'supplier-1',
  String name = 'Proveedor de prueba',
  bool isActive = true,
}) {
  final now = DateTime(2026, 1, 1);

  return Supplier(
    id: id,
    name: name,
    isActive: isActive,
    createdAt: now,
    updatedAt: now,
  );
}
