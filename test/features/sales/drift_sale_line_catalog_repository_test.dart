import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/sales/data/drift_sale_line_catalog_repository.dart';
import 'package:gestion_comercial/features/sales/domain/entities/sale_line_catalog.dart';

void main() {
  late AppDatabase database;
  late DriftSaleLineCatalogRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DriftSaleLineCatalogRepository(database);

    await database
        .into(database.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: 'CUP',
            name: 'Peso cubano',
            symbol: r'$',
            decimalDigits: const Value(2),
          ),
        );

    await database
        .into(database.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: 'USD',
            name: 'Dólar estadounidense',
            symbol: r'$',
            decimalDigits: const Value(3),
          ),
        );
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> createProduct({
    required String id,
    required String sku,
    required String name,
    bool isActive = true,
    bool trackInventory = true,
  }) async {
    await database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: id,
            sku: sku,
            name: name,
            isActive: Value(isActive),
            trackInventory: Value(trackInventory),
          ),
        );
  }

  Future<void> addPrice({
    required String productId,
    required String currencyCode,
    required int amountMinorUnits,
  }) async {
    await database
        .into(database.productPrices)
        .insert(
          ProductPricesCompanion.insert(
            productId: productId,
            currencyCode: currencyCode,
            amountMinorUnits: amountMinorUnits,
          ),
        );
  }

  group('DriftSaleLineCatalogRepository', () {
    test('devuelve productos activos ordenados por nombre', () async {
      await createProduct(id: 'product-2', sku: 'P-002', name: 'Zanahoria');

      await createProduct(id: 'product-1', sku: 'P-001', name: 'Arroz');

      await createProduct(
        id: 'product-inactive',
        sku: 'P-003',
        name: 'Producto inactivo',
        isActive: false,
      );

      final catalog = await repository.getCatalog('CUP');

      expect(catalog.products.map((product) => product.id).toList(), [
        'product-1',
        'product-2',
      ]);
      expect(catalog.products.every((product) => product.isActive), isTrue);
    });

    test('devuelve precios únicamente de la moneda solicitada', () async {
      await createProduct(id: 'product-1', sku: 'P-001', name: 'Producto');

      await addPrice(
        productId: 'product-1',
        currencyCode: 'CUP',
        amountMinorUnits: 12500,
      );

      await addPrice(
        productId: 'product-1',
        currencyCode: 'USD',
        amountMinorUnits: 450,
      );

      final cupCatalog = await repository.getCatalog('CUP');
      final usdCatalog = await repository.getCatalog('USD');

      expect(cupCatalog.prices, {'product-1': 12500});
      expect(usdCatalog.prices, {'product-1': 450});
    });

    test('normaliza el código de moneda recibido', () async {
      await createProduct(id: 'product-1', sku: 'P-001', name: 'Producto');

      await addPrice(
        productId: 'product-1',
        currencyCode: 'CUP',
        amountMinorUnits: 12500,
      );

      final catalog = await repository.getCatalog(' cup ');

      expect(catalog.prices, {'product-1': 12500});
      expect(catalog.currencyDigits, 2);
    });

    test('devuelve el saldo generado por los triggers de inventario', () async {
      await createProduct(
        id: 'product-1',
        sku: 'P-001',
        name: 'Producto con inventario',
      );

      await database
          .into(database.inventoryMovements)
          .insert(
            InventoryMovementsCompanion.insert(
              id: 'movement-1',
              productId: 'product-1',
              movementType: 'entry',
              quantityMilliUnits: 2500,
              reason: 'Entrada de prueba',
            ),
          );

      final catalog = await repository.getCatalog('CUP');

      expect(catalog.stock['product-1'], 2500);
    });

    test('devuelve precisión monetaria de la moneda seleccionada', () async {
      final cupCatalog = await repository.getCatalog('CUP');
      final usdCatalog = await repository.getCatalog('USD');

      expect(cupCatalog.currencyDigits, 2);
      expect(usdCatalog.currencyDigits, 3);
    });

    test('rechaza una moneda inexistente', () async {
      await expectLater(
        repository.getCatalog('EUR'),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'La moneda de la venta no existe.',
          ),
        ),
      );
    });

    test('devuelve un catálogo vacío cuando no hay productos', () async {
      final catalog = await repository.getCatalog('CUP');

      expect(catalog, isA<SaleLineCatalog>());
      expect(catalog.products, isEmpty);
      expect(catalog.prices, isEmpty);
      expect(catalog.stock, isEmpty);
      expect(catalog.currencyDigits, 2);
    });
  });
}
