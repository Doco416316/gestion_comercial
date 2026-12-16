import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/core/database/app_database.dart'
    hide Customer;
import 'package:gestion_comercial/features/customers/data/drift_customer_repository.dart';
import 'package:gestion_comercial/features/customers/domain/entities/customer.dart'
    as domain;
import 'package:gestion_comercial/features/customers/domain/enums/customer_type.dart';
import 'package:gestion_comercial/features/customers/domain/errors/customer_errors.dart';
import 'package:gestion_comercial/features/customers/domain/value_objects/customer_draft.dart';
import 'package:gestion_comercial/features/customers/domain/value_objects/customer_query.dart';

void main() {
  late AppDatabase database;
  late DriftCustomerRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DriftCustomerRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  CustomerDraft draft({
    CustomerType customerType = CustomerType.individual,
    String name = 'Cliente de prueba',
    String? commercialName,
    String? documentType,
    String? documentNumber,
    String? phone,
    String? email,
    String? address,
    String? municipality,
    String? province,
    String? country,
    String? contactPerson,
    String? notes,
  }) {
    return CustomerDraft(
      customerType: customerType,
      name: name,
      commercialName: commercialName,
      documentType: documentType,
      documentNumber: documentNumber,
      phone: phone,
      email: email,
      address: address,
      municipality: municipality,
      province: province,
      country: country,
      contactPerson: contactPerson,
      notes: notes,
    );
  }

  group('create', () {
    test('crea y devuelve una entidad de dominio con UUID', () async {
      final customer = await repository.create(
        draft(
          name: '  Ana PÃƒÆ’Ã‚Â©rez  ',
          commercialName: 'Tienda Ana',
          documentType: 'CI',
          documentNumber: '123456',
          phone: '55512345',
          email: 'ana@example.com',
          address: 'Calle 1',
          municipality: 'Centro',
          province: 'Habana',
          country: 'Cuba',
          contactPerson: 'Ana',
          notes: 'Preferente',
        ),
      );

      expect(customer, isA<domain.Customer>());
      expect(customer.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(customer.name, 'Ana PÃƒÆ’Ã‚Â©rez');
      expect(customer.customerType, CustomerType.individual);
      expect(customer.commercialName, 'Tienda Ana');
      expect(customer.documentType, 'CI');
      expect(customer.documentNumber, '123456');
      expect(customer.phone, '55512345');
      expect(customer.email, 'ana@example.com');
      expect(customer.address, 'Calle 1');
      expect(customer.municipality, 'Centro');
      expect(customer.province, 'Habana');
      expect(customer.country, 'Cuba');
      expect(customer.contactPerson, 'Ana');
      expect(customer.notes, 'Preferente');
      expect(customer.isActive, isTrue);
      expect(customer.createdAt, isA<DateTime>());
      expect(customer.updatedAt, isA<DateTime>());
    });

    test('conserva los opcionales normalizados como null', () async {
      final customer = await repository.create(
        draft(commercialName: '  ', phone: '', email: ' ', notes: ''),
      );

      expect(customer.commercialName, isNull);
      expect(customer.phone, isNull);
      expect(customer.email, isNull);
      expect(customer.notes, isNull);
    });

    test('traduce el documento duplicado al error de dominio', () async {
      await repository.create(draft(documentType: 'CI', documentNumber: '111'));

      await expectLater(
        repository.create(
          draft(name: 'Otro', documentType: 'CI', documentNumber: '111'),
        ),
        throwsA(isA<DuplicateCustomerDocument>()),
      );
    });

    test('permite el mismo nÃºmero con distinto tipo documental', () async {
      await repository.create(
        draft(
          name: 'Primer cliente',
          documentType: 'CI',
          documentNumber: '123456',
        ),
      );

      final second = await repository.create(
        draft(
          name: 'Segundo cliente',
          documentType: 'PASSPORT',
          documentNumber: '123456',
        ),
      );

      expect(second.name, 'Segundo cliente');
      expect(second.documentType, 'PASSPORT');
      expect(second.documentNumber, '123456');
    });
  });

  group('findById', () {
    test('devuelve null si no existe', () async {
      expect(await repository.findById('inexistente'), isNull);
    });

    test('convierte el modelo Drift a entidad de dominio', () async {
      final created = await repository.create(draft());
      final found = await repository.findById(created.id);

      expect(found, isA<domain.Customer>());
      expect(found?.id, created.id);
      expect(found?.customerType, CustomerType.individual);
    });
  });

  group('update', () {
    test('actualiza los datos editables', () async {
      final created = await repository.create(draft());

      final updated = await repository.update(
        created.id,
        draft(
          customerType: CustomerType.business,
          name: 'Empresa nueva',
          commercialName: 'Comercial nueva',
          documentType: 'RUC',
          documentNumber: '222',
          phone: '55500000',
          email: 'empresa@example.com',
        ),
      );

      expect(updated.id, created.id);
      expect(updated.customerType, CustomerType.business);
      expect(updated.name, 'Empresa nueva');
      expect(updated.commercialName, 'Comercial nueva');
      expect(updated.documentType, 'RUC');
      expect(updated.documentNumber, '222');
      expect(updated.phone, '55500000');
      expect(updated.email, 'empresa@example.com');
      expect(updated.createdAt, created.createdAt);
      expect(updated.updatedAt.isBefore(created.updatedAt), isFalse);
    });

    test('normaliza los campos opcionales durante la actualización', () async {
      final created = await repository.create(
        draft(commercialName: 'Comercio anterior', phone: '55512345'),
      );

      final updated = await repository.update(
        created.id,
        draft(
          commercialName: '   ',
          phone: '',
          email: ' ',
          address: '',
          notes: '   ',
        ),
      );

      expect(updated.commercialName, isNull);
      expect(updated.phone, isNull);
      expect(updated.email, isNull);
      expect(updated.address, isNull);
      expect(updated.notes, isNull);
    });

    test('no cambia updatedAt si los datos no cambian', () async {
      final initialDraft = draft();
      final created = await repository.create(initialDraft);

      final unchanged = await repository.update(created.id, initialDraft);

      expect(unchanged.updatedAt, created.updatedAt);
      expect(unchanged.createdAt, created.createdAt);
    });

    test('lanza CustomerNotFound para un identificador inexistente', () {
      return expectLater(
        repository.update('inexistente', draft()),
        throwsA(isA<CustomerNotFound>()),
      );
    });

    test('traduce duplicados durante actualización', () async {
      await repository.create(
        draft(name: 'Primero', documentType: 'CI', documentNumber: '111'),
      );
      final second = await repository.create(draft(name: 'Segundo'));

      await expectLater(
        repository.update(
          second.id,
          draft(name: 'Segundo', documentType: 'CI', documentNumber: '111'),
        ),
        throwsA(isA<DuplicateCustomerDocument>()),
      );
    });
  });

  group('getAll', () {
    test('busca parcialmente en los seis campos aprobados', () async {
      await repository.create(draft(name: 'Nombre buscable'));

      await repository.create(
        draft(name: 'Otro', commercialName: 'Comercial comercialbusqueda'),
      );

      await repository.create(
        draft(
          name: 'Otro 2',
          documentType: 'TIPObusqueda',
          documentNumber: '1',
        ),
      );

      await repository.create(
        draft(
          name: 'Otro 3',
          documentType: 'CI',
          documentNumber: 'NUMERObusqueda',
        ),
      );

      await repository.create(draft(name: 'Otro 4', phone: 'telefonobusqueda'));

      await repository.create(
        draft(name: 'Otro 5', email: 'correobusqueda@test.com'),
      );

      for (final term in [
        'buscable',
        'comercialbusqueda',
        'tipobusqueda',
        'numerobusqueda',
        'telefonobusqueda',
        'correobusqueda',
      ]) {
        final page = await repository.getAll(CustomerQuery(searchText: term));
        expect(page.totalItems, 1, reason: 'TÃƒÆ’Ã‚Â©rmino: $term');
      }
    });

    test('trata % y _ como caracteres literales', () async {
      await repository.create(draft(name: 'Cliente 100% real'));
      await repository.create(draft(name: 'Cliente 100X real'));
      await repository.create(draft(name: 'Cliente_a'));

      final percent = await repository.getAll(CustomerQuery(searchText: '%'));
      final underscore = await repository.getAll(
        CustomerQuery(searchText: '_'),
      );

      expect(percent.items.map((item) => item.name), ['Cliente 100% real']);
      expect(underscore.items.map((item) => item.name), ['Cliente_a']);
    });

    test(
      'excluye inactivos por defecto e incluye cuando se solicita',
      () async {
        final active = await repository.create(draft(name: 'Activo'));
        final inactive = await repository.create(draft(name: 'Inactivo'));
        await repository.setActive(inactive.id, false);

        final defaultPage = await repository.getAll(CustomerQuery());
        final allPage = await repository.getAll(
          CustomerQuery(includeInactive: true),
        );

        expect(defaultPage.items.map((item) => item.id), [active.id]);
        expect(allPage.totalItems, 2);
      },
    );

    test('combina búsqueda con inclusión de clientes inactivos', () async {
      await repository.create(draft(name: 'Cliente buscado activo'));

      final inactive = await repository.create(
        draft(name: 'Cliente buscado inactivo'),
      );
      await repository.setActive(inactive.id, false);

      await repository.create(draft(name: 'Cliente diferente'));

      final activeResults = await repository.getAll(
        CustomerQuery(searchText: 'buscado'),
      );
      final allResults = await repository.getAll(
        CustomerQuery(searchText: 'buscado', includeInactive: true),
      );

      expect(activeResults.totalItems, 1);
      expect(activeResults.items.single.name, 'Cliente buscado activo');

      expect(allResults.totalItems, 2);
      expect(
        allResults.items.map((item) => item.name),
        containsAll(['Cliente buscado activo', 'Cliente buscado inactivo']),
      );
    });

    test('filtra por tipo y pagina con total correcto', () async {
      await repository.create(draft(name: 'Ana'));
      await repository.create(
        draft(name: 'Beatriz', customerType: CustomerType.business),
      );
      await repository.create(
        draft(name: 'Carla', customerType: CustomerType.business),
      );

      final firstPage = await repository.getAll(
        CustomerQuery(
          customerType: CustomerType.business,
          page: 1,
          pageSize: 1,
        ),
      );
      final secondPage = await repository.getAll(
        CustomerQuery(
          customerType: CustomerType.business,
          page: 2,
          pageSize: 1,
        ),
      );

      expect(firstPage.totalItems, 2);
      expect(firstPage.totalPages, 2);
      expect(firstPage.items.single.name, 'Beatriz');
      expect(secondPage.items.single.name, 'Carla');
    });

    test('ordena por nombre ascendente según SQLite', () async {
      await repository.create(draft(name: 'Zulma'));
      await repository.create(draft(name: 'ana'));
      await repository.create(draft(name: 'Carlos'));

      final page = await repository.getAll(CustomerQuery());

      expect(page.items.map((item) => item.name), ['Carlos', 'Zulma', 'ana']);
    });
  });

  group('setActive', () {
    test('desactiva y reactiva sin eliminar el cliente', () async {
      final created = await repository.create(draft());

      final inactive = await repository.setActive(created.id, false);
      expect(inactive.isActive, isFalse);

      final reactivated = await repository.setActive(created.id, true);
      expect(reactivated.isActive, isTrue);
      expect(await repository.findById(created.id), isNotNull);
    });

    test('no cambia updatedAt cuando el estado ya coincide', () async {
      final created = await repository.create(draft());

      final unchanged = await repository.setActive(created.id, true);

      expect(unchanged.updatedAt, created.updatedAt);
    });

    test('lanza CustomerNotFound si no existe', () {
      return expectLater(
        repository.setActive('inexistente', false),
        throwsA(isA<CustomerNotFound>()),
      );
    });
  });

  group('watchAll', () {
    test('emite entidades y excluye inactivos por defecto', () async {
      await repository.create(draft(name: 'Activo'));
      final inactive = await repository.create(draft(name: 'Inactivo'));
      await repository.setActive(inactive.id, false);

      final activeItems = await repository.watchAll().first;
      final allItems = await repository.watchAll(includeInactive: true).first;

      expect(activeItems.map((item) => item.name), ['Activo']);
      expect(allItems, hasLength(2));
    });

    test('reacciona a inserciones y cambios de estado', () async {
      final iterator = StreamIterator(repository.watchAll());

      try {
        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);

        final customer = await repository.create(
          draft(name: 'Cliente reactivo'),
        );

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current.map((item) => item.name), ['Cliente reactivo']);

        await repository.setActive(customer.id, false);

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);
      } finally {
        await iterator.cancel();
      }
    });
  });
}
