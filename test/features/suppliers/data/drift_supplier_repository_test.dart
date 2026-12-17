import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/core/database/app_database.dart'
    hide Supplier;
import 'package:gestion_comercial/features/suppliers/data/drift_supplier_repository.dart';
import 'package:gestion_comercial/features/suppliers/domain/entities/supplier.dart'
    as domain;
import 'package:gestion_comercial/features/suppliers/domain/errors/supplier_errors.dart';
import 'package:gestion_comercial/features/suppliers/domain/value_objects/supplier_draft.dart';

void main() {
  late AppDatabase database;
  late DriftSupplierRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DriftSupplierRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  SupplierDraft draft({
    String name = 'Proveedor de prueba',
    String? taxId,
    String? phone,
    String? email,
    String? address,
    String? notes,
  }) {
    return SupplierDraft(
      name: name,
      taxId: taxId,
      phone: phone,
      email: email,
      address: address,
      notes: notes,
    );
  }

  group('create', () {
    test('crea una entidad de dominio con UUID y todos sus campos', () async {
      final supplier = await repository.create(
        draft(
          name: 'Distribuidora Central',
          taxId: '123456789',
          phone: '55512345',
          email: 'contacto@example.com',
          address: 'Calle Principal',
          notes: 'Proveedor habitual',
        ),
      );

      expect(supplier, isA<domain.Supplier>());
      expect(supplier.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(supplier.name, 'Distribuidora Central');
      expect(supplier.taxId, '123456789');
      expect(supplier.phone, '55512345');
      expect(supplier.email, 'contacto@example.com');
      expect(supplier.address, 'Calle Principal');
      expect(supplier.notes, 'Proveedor habitual');
      expect(supplier.isActive, isTrue);
      expect(supplier.createdAt, isA<DateTime>());
      expect(supplier.updatedAt, isA<DateTime>());
    });

    test('conserva los campos opcionales normalizados como null', () async {
      final supplier = await repository.create(
        draft(taxId: ' ', phone: '', email: '  ', address: '', notes: ' '),
      );

      expect(supplier.taxId, isNull);
      expect(supplier.phone, isNull);
      expect(supplier.email, isNull);
      expect(supplier.address, isNull);
      expect(supplier.notes, isNull);
    });
  });

  group('findById', () {
    test('devuelve null cuando el proveedor no existe', () async {
      expect(await repository.findById('inexistente'), isNull);
    });

    test('convierte correctamente el registro Drift a dominio', () async {
      final created = await repository.create(draft());
      final found = await repository.findById(created.id);

      expect(found, isA<domain.Supplier>());
      expect(found?.id, created.id);
      expect(found?.name, created.name);
    });
  });

  group('update', () {
    test('actualiza los campos editables', () async {
      final created = await repository.create(draft());

      final updated = await repository.update(
        created.id,
        draft(
          name: 'Proveedor actualizado',
          taxId: 'ABC123',
          phone: '55522222',
          email: 'nuevo@example.com',
          address: 'Nueva dirección',
          notes: 'Datos actualizados',
        ),
      );

      expect(updated.id, created.id);
      expect(updated.name, 'Proveedor actualizado');
      expect(updated.taxId, 'ABC123');
      expect(updated.phone, '55522222');
      expect(updated.email, 'nuevo@example.com');
      expect(updated.address, 'Nueva dirección');
      expect(updated.notes, 'Datos actualizados');
      expect(updated.createdAt, created.createdAt);
      expect(updated.updatedAt.isBefore(created.updatedAt), isFalse);
    });

    test('no cambia updatedAt si los datos no cambian', () async {
      final initialDraft = draft();
      final created = await repository.create(initialDraft);

      final unchanged = await repository.update(created.id, initialDraft);

      expect(unchanged.updatedAt, created.updatedAt);
      expect(unchanged.createdAt, created.createdAt);
    });

    test('lanza SupplierNotFound si no existe', () {
      return expectLater(
        repository.update('inexistente', draft()),
        throwsA(isA<SupplierNotFound>()),
      );
    });

    test('normaliza los opcionales durante la actualización', () async {
      final created = await repository.create(
        draft(taxId: 'ABC123', phone: '55512345'),
      );

      final updated = await repository.update(
        created.id,
        draft(taxId: ' ', phone: '', email: ' ', address: '', notes: '  '),
      );

      expect(updated.taxId, isNull);
      expect(updated.phone, isNull);
      expect(updated.email, isNull);
      expect(updated.address, isNull);
      expect(updated.notes, isNull);
    });
  });

  group('search', () {
    test('busca por nombre e identificación fiscal', () async {
      await repository.create(draft(name: 'Distribuidora Central'));

      await repository.create(
        draft(name: 'Proveedor materiales', taxId: 'ABC-12345'),
      );

      expect(await repository.search('Central'), hasLength(1));

      final byTaxId = await repository.search('ABC-12345');

      expect(byTaxId, hasLength(1));
      expect(byTaxId.first.taxId, 'ABC-12345');
    });

    test('excluye inactivos por defecto', () async {
      final created = await repository.create(
        draft(name: 'Proveedor especial'),
      );

      await repository.setActive(created.id, false);

      expect(await repository.search('especial'), isEmpty);
    });

    test('permite buscar inactivos explícitamente', () async {
      final created = await repository.create(
        draft(name: 'Proveedor especial'),
      );

      await repository.setActive(created.id, false);

      final results = await repository.search(
        'especial',
        includeInactive: true,
      );

      expect(results, hasLength(1));
      expect(results.first.id, created.id);
    });

    test('una búsqueda vacía devuelve una lista vacía', () async {
      await repository.create(draft());

      expect(await repository.search('   '), isEmpty);
    });
  });

  group('setActive', () {
    test('desactiva y reactiva sin eliminar el proveedor', () async {
      final created = await repository.create(draft());

      final inactive = await repository.setActive(created.id, false);

      expect(inactive.isActive, isFalse);
      expect(await repository.findById(created.id), isNotNull);

      final reactivated = await repository.setActive(created.id, true);

      expect(reactivated.isActive, isTrue);
    });

    test('no cambia updatedAt si el estado ya coincide', () async {
      final created = await repository.create(draft());

      final unchanged = await repository.setActive(created.id, true);

      expect(unchanged.updatedAt, created.updatedAt);
    });

    test('lanza SupplierNotFound si no existe', () {
      return expectLater(
        repository.setActive('inexistente', false),
        throwsA(isA<SupplierNotFound>()),
      );
    });
  });

  group('watchAll', () {
    test(
      'excluye inactivos por defecto e incluye cuando se solicita',
      () async {
        await repository.create(draft(name: 'Proveedor activo'));

        final inactive = await repository.create(
          draft(name: 'Proveedor inactivo'),
        );

        await repository.setActive(inactive.id, false);

        final activeItems = await repository.watchAll().first;
        final allItems = await repository.watchAll(includeInactive: true).first;

        expect(activeItems.map((item) => item.name), ['Proveedor activo']);
        expect(allItems, hasLength(2));
      },
    );

    test('reacciona a inserciones y cambios de estado', () async {
      final iterator = StreamIterator(repository.watchAll());

      try {
        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);

        final supplier = await repository.create(
          draft(name: 'Proveedor reactivo'),
        );

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current.map((item) => item.name), [
          'Proveedor reactivo',
        ]);

        await repository.setActive(supplier.id, false);

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);
      } finally {
        await iterator.cancel();
      }
    });
  });
}
