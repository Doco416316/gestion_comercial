
import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/reports/data/sales_evolution_repository.dart';
import 'package:gestion_comercial/features/reports/domain/sales_evolution.dart';
import 'package:gestion_comercial/features/inventory/data/inventory_repository.dart';
import 'package:gestion_comercial/features/sales/data/sales_repository.dart';
import 'package:gestion_comercial/features/sales/domain/sale_payment_service.dart';
import 'package:gestion_comercial/features/settings/data/exchange_rate_repository.dart';

void main() {
  late AppDatabase database;
  late SalesEvolutionRepository evolutionRepository;
  late SalesRepository salesRepository;
  late ExchangeRateRepository exchangeRateRepository;

  var customerCounter = 0;
  var productCounter = 0;

  final startDate = DateTime(2026, 1, 1);
  final endDate = DateTime(2026, 1, 31);

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());

    evolutionRepository = SalesEvolutionRepository(database);
    salesRepository = SalesRepository(
      database,
      inventoryMovementCorrection: InventoryRepository(database),
    );
    exchangeRateRepository = ExchangeRateRepository(database);

    customerCounter = 0;
    productCounter = 0;
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> insertBaseCurrency() async {
    await database.into(database.currencies).insert(
          CurrenciesCompanion.insert(
            code: 'CUP',
            name: 'Peso cubano',
            symbol: 'CUP',
            isBase: const Value(true),
          ),
        );
  }

  Future<void> insertForeignCurrency() async {
    await database.into(database.currencies).insert(
          CurrenciesCompanion.insert(
            code: 'USD',
            name: 'Dólar estadounidense',
            symbol: 'USD',
          ),
        );
  }

  Future<void> registerRate({
    required String currencyCode,
    required String rate,
    required DateTime effectiveAt,
  }) async {
    await exchangeRateRepository.registerRate(
      currencyCode: currencyCode,
      rateToBase: Decimal.parse(rate),
      effectiveAt: effectiveAt,
    );
  }

  Future<String> createCustomer() async {
    customerCounter++;
    final id = 'customer-$customerCounter';

    await database.into(database.customers).insert(
          CustomersCompanion.insert(
            id: id,
            customerType: 'individual',
            name: 'Cliente $customerCounter',
          ),
        );

    return id;
  }

  Future<String> createProduct() async {
    productCounter++;
    final id = 'product-$productCounter';

    await database.into(database.products).insert(
          ProductsCompanion.insert(
            id: id,
            sku: 'SKU-$productCounter',
            name: 'Producto $productCounter',
            unit: const Value('unidad'),
            trackInventory: const Value(false),
          ),
        );

    return id;
  }

  Future<String> createSale({
    required DateTime saleDate,
    required int totalMinorUnits,
    String currencyCode = 'CUP',
    bool confirm = true,
  }) async {
    final customerId = await createCustomer();
    final productId = await createProduct();

    final saleId = await salesRepository.createDraft(
      customerId: customerId,
      saleDate: saleDate,
      currencyCode: currencyCode,
      paymentType: SalePaymentType.credit,
    );

    await salesRepository.addDetail(
      saleId: saleId,
      productId: productId,
      quantityMilliUnits: 1000,
      unitPriceMinorUnits: totalMinorUnits,
    );

    if (confirm) {
      await salesRepository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 0,
      );
    }

    return saleId;
  }

  group('SalesEvolutionRepository', () {
    test('rechaza un rango de fechas invertido', () async {
      await insertBaseCurrency();

      expect(
        () => evolutionRepository.watchEvolution(
          startDate: DateTime(2026, 1, 16),
          endDate: DateTime(2026, 1, 15),
          granularity: SalesEvolutionGranularity.day,
        ),
        throwsArgumentError,
      );
    });

    test('rechaza la consulta cuando no existe moneda base', () async {
      await expectLater(
        evolutionRepository
            .watchEvolution(
              startDate: startDate,
              endDate: endDate,
              granularity: SalesEvolutionGranularity.day,
            )
            .first,
        throwsStateError,
      );
    });

    test('agrupa las ventas por día e incluye días sin ventas', () async {
      await insertBaseCurrency();

      await createSale(
        saleDate: DateTime(2026, 1, 2, 10),
        totalMinorUnits: 10000,
      );

      await createSale(
        saleDate: DateTime(2026, 1, 4, 18),
        totalMinorUnits: 25000,
      );

      final evolution = await evolutionRepository
          .watchEvolution(
            startDate: DateTime(2026, 1, 2),
            endDate: DateTime(2026, 1, 4),
            granularity: SalesEvolutionGranularity.day,
          )
          .first;

      expect(evolution.baseCurrencyCode, 'CUP');
      expect(evolution.baseCurrencySymbol, 'CUP');
      expect(evolution.baseCurrencyDecimalDigits, 2);

      expect(evolution.points, hasLength(3));

      expect(evolution.points[0].periodStart, DateTime(2026, 1, 2));
      expect(evolution.points[0].salesCount, 1);
      expect(evolution.points[0].totalBaseMinorUnits, 10000);

      expect(evolution.points[1].periodStart, DateTime(2026, 1, 3));
      expect(evolution.points[1].salesCount, 0);
      expect(evolution.points[1].totalBaseMinorUnits, 0);

      expect(evolution.points[2].periodStart, DateTime(2026, 1, 4));
      expect(evolution.points[2].salesCount, 1);
      expect(evolution.points[2].totalBaseMinorUnits, 25000);

      expect(evolution.totalSalesCount, 2);
      expect(evolution.totalBaseMinorUnits, 35000);
    });

    test('agrupa las semanas comenzando el lunes', () async {
      await insertBaseCurrency();

      await createSale(
        saleDate: DateTime(2026, 1, 7),
        totalMinorUnits: 10000,
      );

      await createSale(
        saleDate: DateTime(2026, 1, 14),
        totalMinorUnits: 20000,
      );

      final evolution = await evolutionRepository
          .watchEvolution(
            startDate: DateTime(2026, 1, 7),
            endDate: DateTime(2026, 1, 14),
            granularity: SalesEvolutionGranularity.week,
          )
          .first;

      expect(evolution.points, hasLength(2));

      expect(evolution.points[0].periodStart, DateTime(2026, 1, 5));
      expect(evolution.points[0].salesCount, 1);
      expect(evolution.points[0].totalBaseMinorUnits, 10000);

      expect(evolution.points[1].periodStart, DateTime(2026, 1, 12));
      expect(evolution.points[1].salesCount, 1);
      expect(evolution.points[1].totalBaseMinorUnits, 20000);
    });

    test('agrupa por mes e incluye meses sin ventas', () async {
      await insertBaseCurrency();

      await createSale(
        saleDate: DateTime(2026, 1, 15),
        totalMinorUnits: 10000,
      );

      await createSale(
        saleDate: DateTime(2026, 3, 10),
        totalMinorUnits: 30000,
      );

      final evolution = await evolutionRepository
          .watchEvolution(
            startDate: DateTime(2026, 1, 1),
            endDate: DateTime(2026, 3, 31),
            granularity: SalesEvolutionGranularity.month,
          )
          .first;

      expect(evolution.points, hasLength(3));

      expect(evolution.points[0].periodStart, DateTime(2026, 1));
      expect(evolution.points[0].salesCount, 1);
      expect(evolution.points[0].totalBaseMinorUnits, 10000);

      expect(evolution.points[1].periodStart, DateTime(2026, 2));
      expect(evolution.points[1].salesCount, 0);
      expect(evolution.points[1].totalBaseMinorUnits, 0);

      expect(evolution.points[2].periodStart, DateTime(2026, 3));
      expect(evolution.points[2].salesCount, 1);
      expect(evolution.points[2].totalBaseMinorUnits, 30000);
    });

    test(
      'utiliza la tasa histórica de la venta aunque después cambie',
      () async {
        await insertBaseCurrency();
        await insertForeignCurrency();

        await registerRate(
          currencyCode: 'USD',
          rate: '400',
          effectiveAt: DateTime(2026, 1, 1),
        );

        await createSale(
          saleDate: DateTime(2026, 1, 15),
          totalMinorUnits: 10000,
          currencyCode: 'USD',
        );

        await registerRate(
          currencyCode: 'USD',
          rate: '500',
          effectiveAt: DateTime(2026, 1, 20),
        );

        final evolution = await evolutionRepository
            .watchEvolution(
              startDate: DateTime(2026, 1, 15),
              endDate: DateTime(2026, 1, 15),
              granularity: SalesEvolutionGranularity.day,
            )
            .first;

        expect(evolution.totalSalesCount, 1);
        expect(evolution.totalBaseMinorUnits, 4000000);
      },
    );

    test(
      'excluye borradores y ventas canceladas',
      () async {
        await insertBaseCurrency();

        await createSale(
          saleDate: DateTime(2026, 1, 10),
          totalMinorUnits: 10000,
          confirm: false,
        );

        final cancelledSaleId = await createSale(
          saleDate: DateTime(2026, 1, 11),
          totalMinorUnits: 20000,
        );

        await salesRepository.cancelSale(
          saleId: cancelledSaleId,
          reason: 'Cancelación para prueba de evolución',
        );

        await createSale(
          saleDate: DateTime(2026, 1, 12),
          totalMinorUnits: 30000,
        );

        final evolution = await evolutionRepository
            .watchEvolution(
              startDate: DateTime(2026, 1, 10),
              endDate: DateTime(2026, 1, 12),
              granularity: SalesEvolutionGranularity.day,
            )
            .first;

        expect(evolution.totalSalesCount, 1);
        expect(evolution.totalBaseMinorUnits, 30000);

        expect(evolution.points[0].salesCount, 0);
        expect(evolution.points[1].salesCount, 0);
        expect(evolution.points[2].salesCount, 1);
      },
    );

    test(
      'emite una nueva evolución cuando se confirma una venta',
      () async {
        await insertBaseCurrency();

        final firstEmission = Completer<SalesEvolution>();
        final updatedEmission = Completer<SalesEvolution>();

        final subscription = evolutionRepository
            .watchEvolution(
              startDate: DateTime(2026, 1, 1),
              endDate: DateTime(2026, 1, 3),
              granularity: SalesEvolutionGranularity.day,
            )
            .listen((evolution) {
          if (!firstEmission.isCompleted) {
            firstEmission.complete(evolution);
          }

          if (evolution.totalSalesCount > 0 &&
              !updatedEmission.isCompleted) {
            updatedEmission.complete(evolution);
          }
        });

        try {
          final initial = await firstEmission.future.timeout(
            const Duration(seconds: 5),
          );

          expect(initial.totalSalesCount, 0);
          expect(initial.totalBaseMinorUnits, 0);

          await createSale(
            saleDate: DateTime(2026, 1, 2),
            totalMinorUnits: 15000,
          );

          final updated = await updatedEmission.future.timeout(
            const Duration(seconds: 5),
          );

          expect(updated.totalSalesCount, 1);
          expect(updated.totalBaseMinorUnits, 15000);
          expect(updated.points[1].salesCount, 1);
          expect(updated.points[1].totalBaseMinorUnits, 15000);
        } finally {
          await subscription.cancel();
        }
      },
    );
  });
}
