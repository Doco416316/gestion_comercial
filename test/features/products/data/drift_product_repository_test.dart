import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/products/data/drift_product_repository.dart';
import 'package:gestion_comercial/features/products/domain/entities/product.dart'
    as domain;
import 'package:gestion_comercial/features/products/domain/entities/product_price.dart'
    as domain;
import 'package:gestion_comercial/features/products/domain/errors/product_errors.dart';
import 'package:gestion_comercial/features/products/domain/value_objects/product_draft.dart';

void main() {
  late AppDatabase database;
  late DriftProductRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DriftProductRepository(database);

    await database
        .into(database.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: 'CUP',
            name: 'Peso cubano',
            symbol: r'$',
          ),
        );

    await database
        .into(database.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: 'USD',
            name: 'Dólar estadounidense',
            symbol: r'$',
          ),
        );
  });

  tearDown(() async {
    await database.close();
  });

  ProductDraft draft({
    String sku = 'TEST-001',
    String name = 'Producto de prueba',
    String? description,
    String? category,
    String unit = 'unidad',
    bool trackInventory = true,
  }) {
    return ProductDraft(
      sku: sku,
      name: name,
      description: description,
      category: category,
      unit: unit,
      trackInventory: trackInventory,
    );
  }

  Future<String> createProduct({
    String sku = 'TEST-001',
    String name = 'Producto de prueba',
    String unit = 'unidad',
    bool trackInventory = true,
  }) {
    return repository.createProduct(
      draft(sku: sku, name: name, unit: unit, trackInventory: trackInventory),
    );
  }

  Future<void> addInventoryMovement(
    String productId, {
    int quantityMilliUnits = 1000,
  }) async {
    await database
        .into(database.inventoryMovements)
        .insert(
          InventoryMovementsCompanion.insert(
            id: 'movement-$productId',
            productId: productId,
            movementType: 'entry',
            quantityMilliUnits: quantityMilliUnits,
            reason: 'Entrada de prueba',
          ),
        );
  }

  group('createProduct', () {
    test('crea un producto y devuelve un UUID', () async {
      final id = await repository.createProduct(
        draft(
          sku: 'llav-001',
          name: 'Llavero personalizado',
          description: 'Descripción',
          category: 'Accesorios',
        ),
      );

      final product = await repository.findById(id);

      expect(id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(product, isA<domain.Product>());
      expect(product!.sku, 'LLAV-001');
      expect(product.name, 'Llavero personalizado');
      expect(product.description, 'Descripción');
      expect(product.category, 'Accesorios');
      expect(product.unit, 'unidad');
      expect(product.trackInventory, isTrue);
      expect(product.isActive, isTrue);
    });

    test('rechaza un SKU duplicado sin distinguir mayúsculas', () async {
      await createProduct(sku: 'LLAV-100');

      await expectLater(
        createProduct(sku: 'llav-100'),
        throwsA(isA<DuplicateProductSku>()),
      );
    });

    test('inicializa el saldo de inventario en cero', () async {
      final id = await createProduct();

      final balance = await (database.select(
        database.inventoryBalances,
      )..where((table) => table.productId.equals(id))).getSingleOrNull();

      expect(balance, isNotNull);
      expect(balance!.quantityMilliUnits, 0);
    });
  });

  group('findById y findBySku', () {
    test('devuelve null cuando el producto no existe', () async {
      expect(await repository.findById('inexistente'), isNull);
    });

    test('busca por SKU normalizado', () async {
      final id = await createProduct(sku: 'LLAV-200');

      final product = await repository.findBySku(' llav-200 ');

      expect(product, isA<domain.Product>());
      expect(product!.id, id);
    });

    test('devuelve null cuando el SKU no existe', () async {
      expect(await repository.findBySku('NO-EXISTE'), isNull);
    });
  });

  group('updateProduct', () {
    test('actualiza los datos descriptivos', () async {
      final id = await createProduct(sku: 'LLAV-300');

      await repository.updateProduct(
        id: id,
        draft: draft(
          sku: 'LLAV-301',
          name: 'Producto actualizado',
          description: 'Nueva descripción',
          category: 'Nueva categoría',
        ),
      );

      final product = await repository.findById(id);

      expect(product!.sku, 'LLAV-301');
      expect(product.name, 'Producto actualizado');
      expect(product.description, 'Nueva descripción');
      expect(product.category, 'Nueva categoría');
    });

    test(
      'permite cambiar unidad con saldo inicial cero y sin movimientos',
      () async {
        final id = await createProduct();

        await repository.updateProduct(
          id: id,
          draft: draft(unit: 'kg', trackInventory: false),
        );

        final product = await repository.findById(id);

        expect(product!.unit, 'kg');
        expect(product.trackInventory, isFalse);
      },
    );

    test('rechaza cambiar unidad cuando existen movimientos', () async {
      final id = await createProduct();
      await addInventoryMovement(id);

      await expectLater(
        repository.updateProduct(
          id: id,
          draft: draft(unit: 'kg'),
        ),
        throwsA(isA<ProductInventoryConfigurationLocked>()),
      );

      final product = await repository.findById(id);
      expect(product!.unit, 'unidad');
    });

    test(
      'rechaza cambiar control de inventario cuando hay movimientos',
      () async {
        final id = await createProduct();
        await addInventoryMovement(id);

        await expectLater(
          repository.updateProduct(id: id, draft: draft(trackInventory: false)),
          throwsA(isA<ProductInventoryConfigurationLocked>()),
        );

        final product = await repository.findById(id);
        expect(product!.trackInventory, isTrue);
      },
    );

    test(
      'rechaza cambiar unidad cuando existe saldo distinto de cero',
      () async {
        final id = await createProduct();
        await addInventoryMovement(id, quantityMilliUnits: 2500);

        await expectLater(
          repository.updateProduct(
            id: id,
            draft: draft(unit: 'kg'),
          ),
          throwsA(isA<ProductInventoryConfigurationLocked>()),
        );

        final product = await repository.findById(id);
        expect(product!.unit, 'unidad');

        final balance = await (database.select(
          database.inventoryBalances,
        )..where((table) => table.productId.equals(id))).getSingle();

        expect(balance.quantityMilliUnits, 2500);
      },
    );

    test(
      'permite editar datos descriptivos aunque existan movimientos',
      () async {
        final id = await createProduct();
        await addInventoryMovement(id);

        await repository.updateProduct(
          id: id,
          draft: draft(sku: 'UPDATED-001', name: 'Nombre corregido'),
        );

        final product = await repository.findById(id);

        expect(product!.sku, 'UPDATED-001');
        expect(product.name, 'Nombre corregido');
        expect(product.unit, 'unidad');
        expect(product.trackInventory, isTrue);
      },
    );

    test('rechaza actualizar un producto inexistente', () async {
      await expectLater(
        repository.updateProduct(id: 'inexistente', draft: draft()),
        throwsA(isA<ProductNotFound>()),
      );
    });

    test('rechaza un SKU duplicado durante la actualización', () async {
      await createProduct(sku: 'LLAV-400');
      final secondId = await createProduct(sku: 'LLAV-401');

      await expectLater(
        repository.updateProduct(
          id: secondId,
          draft: draft(sku: 'LLAV-400'),
        ),
        throwsA(isA<DuplicateProductSku>()),
      );

      final unchanged = await repository.findById(secondId);
      expect(unchanged!.sku, 'LLAV-401');
    });
  });

  group('watchAll y watchActiveProducts', () {
    test('excluye productos inactivos por defecto', () async {
      await createProduct(sku: 'ACT-001', name: 'Activo');
      final inactiveId = await createProduct(sku: 'INA-001', name: 'Inactivo');

      await repository.setActive(inactiveId, false);

      final products = await repository.watchAll().first;

      expect(products.map((product) => product.name), ['Activo']);
    });

    test('incluye productos inactivos cuando se solicita', () async {
      await createProduct(sku: 'ACT-002', name: 'Activo');
      final inactiveId = await createProduct(sku: 'INA-002', name: 'Inactivo');

      await repository.setActive(inactiveId, false);

      final products = await repository.watchAll(includeInactive: true).first;

      expect(products, hasLength(2));
      expect(products.map((product) => product.name), ['Activo', 'Inactivo']);
    });

    test('watchActiveProducts devuelve solamente activos', () async {
      await createProduct(sku: 'ACT-003');

      final inactiveId = await createProduct(sku: 'INA-003');
      await repository.setActive(inactiveId, false);

      final products = await repository.watchActiveProducts().first;

      expect(products, hasLength(1));
      expect(products.single.isActive, isTrue);
    });

    test('reacciona a inserciones y cambios de estado', () async {
      final iterator = StreamIterator(repository.watchAll());

      try {
        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);

        final id = await createProduct(sku: 'REA-001');

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, hasLength(1));

        await repository.setActive(id, false);

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);
      } finally {
        await iterator.cancel();
      }
    });
  });

  group('setPrice y findPrice', () {
    test('asigna precios independientes en CUP y USD', () async {
      final id = await createProduct();

      await repository.setPrice(
        productId: id,
        currencyCode: 'CUP',
        amountMinorUnits: 25000,
      );

      await repository.setPrice(
        productId: id,
        currencyCode: 'USD',
        amountMinorUnits: 200,
      );

      final cup = await repository.findPrice(
        productId: id,
        currencyCode: 'CUP',
      );

      final usd = await repository.findPrice(
        productId: id,
        currencyCode: 'USD',
      );

      expect(cup, isA<domain.ProductPrice>());
      expect(cup!.amountMinorUnits, 25000);
      expect(usd!.amountMinorUnits, 200);
    });

    test('normaliza el código de moneda', () async {
      final id = await createProduct();

      await repository.setPrice(
        productId: id,
        currencyCode: ' cup ',
        amountMinorUnits: 1000,
      );

      final price = await repository.findPrice(
        productId: id,
        currencyCode: ' cup ',
      );

      expect(price!.currencyCode, 'CUP');
    });

    test('actualiza un precio sin crear duplicados', () async {
      final id = await createProduct();

      await repository.setPrice(
        productId: id,
        currencyCode: 'CUP',
        amountMinorUnits: 1000,
      );

      await repository.setPrice(
        productId: id,
        currencyCode: 'CUP',
        amountMinorUnits: 2000,
      );

      final prices = await repository.watchPrices(id).first;

      expect(prices, hasLength(1));
      expect(prices.single.amountMinorUnits, 2000);
    });

    test('rechaza importes negativos', () async {
      final id = await createProduct();

      expect(
        () => repository.setPrice(
          productId: id,
          currencyCode: 'CUP',
          amountMinorUnits: -1,
        ),
        throwsA(isA<InvalidProductPrice>()),
      );
    });

    test('permite precios iguales a cero', () async {
      final id = await createProduct();

      await repository.setPrice(
        productId: id,
        currencyCode: 'CUP',
        amountMinorUnits: 0,
      );

      final price = await repository.findPrice(
        productId: id,
        currencyCode: 'CUP',
      );

      expect(price!.amountMinorUnits, 0);
    });

    test('rechaza monedas inexistentes', () async {
      final id = await createProduct();

      await expectLater(
        repository.setPrice(
          productId: id,
          currencyCode: 'EUR',
          amountMinorUnits: 100,
        ),
        throwsA(isA<ProductCurrencyUnavailable>()),
      );
    });

    test('rechaza monedas inactivas', () async {
      final id = await createProduct();

      await (database.update(database.currencies)
            ..where((table) => table.code.equals('USD')))
          .write(const CurrenciesCompanion(isActive: Value(false)));

      await expectLater(
        repository.setPrice(
          productId: id,
          currencyCode: 'USD',
          amountMinorUnits: 100,
        ),
        throwsA(isA<ProductCurrencyUnavailable>()),
      );
    });

    test('rechaza asignar precios a productos inactivos', () async {
      final id = await createProduct();
      await repository.setActive(id, false);

      await expectLater(
        repository.setPrice(
          productId: id,
          currencyCode: 'CUP',
          amountMinorUnits: 100,
        ),
        throwsA(isA<ProductUnavailable>()),
      );
    });

    test('devuelve null cuando no existe un precio', () async {
      final id = await createProduct();

      expect(
        await repository.findPrice(productId: id, currencyCode: 'CUP'),
        isNull,
      );
    });
  });

  group('watchPrices', () {
    test('ordena los precios por código de moneda', () async {
      final id = await createProduct();

      await repository.setPrice(
        productId: id,
        currencyCode: 'USD',
        amountMinorUnits: 200,
      );

      await repository.setPrice(
        productId: id,
        currencyCode: 'CUP',
        amountMinorUnits: 25000,
      );

      final prices = await repository.watchPrices(id).first;

      expect(prices.map((price) => price.currencyCode), ['CUP', 'USD']);
    });

    test('reacciona a cambios de precios', () async {
      final id = await createProduct();
      final iterator = StreamIterator(repository.watchPrices(id));

      try {
        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);

        await repository.setPrice(
          productId: id,
          currencyCode: 'CUP',
          amountMinorUnits: 1000,
        );

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, hasLength(1));
        expect(iterator.current.single.amountMinorUnits, 1000);
      } finally {
        await iterator.cancel();
      }
    });
  });

  group('setActive', () {
    test('desactiva y reactiva sin eliminar el producto', () async {
      final id = await createProduct();

      await repository.setActive(id, false);

      var product = await repository.findById(id);
      expect(product, isNotNull);
      expect(product!.isActive, isFalse);

      await repository.setActive(id, true);

      product = await repository.findById(id);
      expect(product!.isActive, isTrue);
    });

    test('no modifica updatedAt si el estado ya coincide', () async {
      final id = await createProduct();
      final initial = await repository.findById(id);

      await repository.setActive(id, true);

      final unchanged = await repository.findById(id);

      expect(unchanged!.updatedAt, initial!.updatedAt);
    });

    test('rechaza cambiar el estado de un producto inexistente', () async {
      await expectLater(
        repository.setActive('inexistente', false),
        throwsA(isA<ProductNotFound>()),
      );
    });
  });
}
