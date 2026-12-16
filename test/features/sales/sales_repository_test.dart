import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/inventory/data/inventory_repository.dart';
import 'package:gestion_comercial/features/sales/data/sales_repository.dart';
import 'package:gestion_comercial/features/sales/domain/sale_payment_service.dart';
import 'package:gestion_comercial/features/settings/data/currency_repository.dart';

void main() {
  late AppDatabase db;
  late SalesRepository repository;
  final date = DateTime(2026, 1, 15);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = SalesRepository(
      db,
      inventoryMovementCorrection: InventoryRepository(db),
    );
  });

  tearDown(() async => db.close());

  Future<void> seedBaseCurrency() async {
    await db
        .into(db.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: 'CUP',
            name: 'Peso cubano',
            symbol: 'CUP',
            isBase: const Value(true),
          ),
        );
  }

  Future<void> seedForeignCurrency({
    String code = 'USD',
    int decimalDigits = 2,
  }) async {
    await db
        .into(db.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: code,
            name: code == 'USD' ? 'Dólar estadounidense' : code,
            symbol: code,
            decimalDigits: Value(decimalDigits),
          ),
        );
  }

  Future<void> seedExchangeRate({
    required String currencyCode,
    required String rate,
    required DateTime effectiveAt,
  }) async {
    await db
        .into(db.exchangeRates)
        .insert(
          ExchangeRatesCompanion.insert(
            id: 'rate-$currencyCode-${effectiveAt.microsecondsSinceEpoch}',
            currencyCode: currencyCode,
            rateToBase: rate,
            effectiveAt: effectiveAt,
          ),
        );
  }

  Future<String> seedCustomer() async {
    const id = 'customer-1';
    await db
        .into(db.customers)
        .insert(
          CustomersCompanion.insert(
            id: id,
            customerType: 'individual',
            name: 'Cliente de prueba',
          ),
        );
    return id;
  }

  Future<String> seedProduct({bool trackInventory = true}) async {
    const id = 'product-1';
    await db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            id: id,
            sku: 'SKU-001',
            name: 'Producto de prueba',
            trackInventory: Value(trackInventory),
          ),
        );
    return id;
  }

  Future<void> seedStock(String productId, int quantity) async {
    await db
        .into(db.inventoryMovements)
        .insert(
          InventoryMovementsCompanion.insert(
            id: 'opening-stock',
            productId: productId,
            movementType: 'entry',
            quantityMilliUnits: quantity,
            reason: 'Existencia inicial',
          ),
        );
  }

  Future<String> draft({
    String? customerId,
    SalePaymentType type = SalePaymentType.credit,
    String currencyCode = 'CUP',
  }) async {
    return repository.createDraft(
      customerId: customerId,
      saleDate: date,
      currencyCode: currencyCode,
      paymentType: type,
    );
  }

  Future<String> createCancelledSale({
    int totalMinorUnits = 10000,
    int initialPaymentMinorUnits = 10000,
  }) async {
    await seedBaseCurrency();

    final productId = await seedProduct(trackInventory: false);
    final saleId = await draft(customerId: await seedCustomer());

    await repository.addDetail(
      saleId: saleId,
      productId: productId,
      quantityMilliUnits: 1000,
      unitPriceMinorUnits: totalMinorUnits,
    );

    await repository.confirmSale(
      saleId: saleId,
      initialPaymentMinorUnits: initialPaymentMinorUnits,
    );

    await repository.cancelSale(
      saleId: saleId,
      reason: 'Cancelación para prueba de devolución',
    );

    return saleId;
  }

  group('SalesRepository - borradores y detalles', () {
    test('rechaza crédito sin cliente registrado', () async {
      await seedBaseCurrency();
      await expectLater(draft(), throwsArgumentError);
    });

    test('permite venta de contado sin cliente', () async {
      await seedBaseCurrency();
      final id = await draft(type: SalePaymentType.cash);
      expect((await repository.findById(id))!.customerId, isNull);
    });

    test(
      'crea borrador y recalcula los importes al agregar una línea',
      () async {
        await seedBaseCurrency();
        final productId = await seedProduct(trackInventory: false);
        final saleId = await draft(customerId: await seedCustomer());

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 2000,
          unitPriceMinorUnits: 5000,
        );

        final sale = await repository.findById(saleId);
        expect(sale!.subtotalMinorUnits, 10000);
        expect(sale.totalMinorUnits, 10000);
        expect(await repository.getDetails(saleId), hasLength(1));
      },
    );

    test('eliminar la última línea devuelve los importes a cero', () async {
      await seedBaseCurrency();
      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      final detailId = await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 1000,
      );

      await repository.removeDetail(saleId: saleId, detailId: detailId);

      final sale = await repository.findById(saleId);
      expect(sale!.totalMinorUnits, 0);
    });
  });

  group('SalesRepository - confirmación e inventario', () {
    test(
      'confirma contado, registra pago total y descuenta inventario',
      () async {
        await seedBaseCurrency();
        final productId = await seedProduct();
        await seedStock(productId, 5000);

        final saleId = await draft(type: SalePaymentType.cash);

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 2000,
          unitPriceMinorUnits: 3000,
        );

        await repository.confirmSale(
          saleId: saleId,
          initialPaymentMinorUnits: 6000,
        );

        final sale = await repository.findById(saleId);
        final balance = await (db.select(
          db.inventoryBalances,
        )..where((r) => r.productId.equals(productId))).getSingle();

        expect(sale!.status, 'confirmed');
        expect(await repository.getPaidAmount(saleId), 6000);
        expect(await repository.getOutstandingBalance(saleId), 0);
        expect(balance.quantityMilliUnits, 3000);
      },
    );

    test(
      'revierte toda la confirmación si no hay existencias suficientes',
      () async {
        await seedBaseCurrency();
        final productId = await seedProduct();
        await seedStock(productId, 1000);

        final saleId = await draft(type: SalePaymentType.cash);

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 2000,
          unitPriceMinorUnits: 3000,
        );

        await expectLater(
          repository.confirmSale(
            saleId: saleId,
            initialPaymentMinorUnits: 6000,
          ),
          throwsA(anything),
        );

        expect((await repository.findById(saleId))!.status, 'draft');
        expect(await repository.getDetails(saleId), hasLength(1));
        expect(await repository.getPayments(saleId), isEmpty);
      },
    );

    test('no confirma contado si no se paga el total', () async {
      await seedBaseCurrency();
      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(type: SalePaymentType.cash);

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 5000,
      );

      await expectLater(
        repository.confirmSale(saleId: saleId, initialPaymentMinorUnits: 1000),
        throwsArgumentError,
      );

      expect((await repository.findById(saleId))!.status, 'draft');
    });

    test('no permite confirmar venta sin detalles', () async {
      await seedBaseCurrency();
      final saleId = await draft(customerId: await seedCustomer());

      await expectLater(
        repository.confirmSale(saleId: saleId),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('SalesRepository - pagos a crédito', () {
    test('guarda la tasa del pago inicial según su fecha y conserva la tasa de la venta', () async {
      await seedBaseCurrency();
      await seedForeignCurrency();

      final paymentDate = date.add(const Duration(days: 5));

      await seedExchangeRate(
        currencyCode: 'USD',
        rate: '25',
        effectiveAt: date,
      );

      await seedExchangeRate(
        currencyCode: 'USD',
        rate: '30',
        effectiveAt: paymentDate,
      );

      final productId = await seedProduct(trackInventory: false);

      final saleId = await repository.createDraft(
        customerId: await seedCustomer(),
        saleDate: date,
        currencyCode: 'USD',
        paymentType: SalePaymentType.credit,
      );

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 10000,
      );

      await repository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 2500,
        paymentDate: paymentDate,
      );

      final sale = await repository.findById(saleId);
      final payments = await repository.getPayments(saleId);

      expect(sale!.exchangeRateToBaseSnapshot, '25');
      expect(payments, hasLength(1));
      expect(payments.single.paymentDate, paymentDate);
      expect(payments.single.exchangeRateToBaseSnapshot, '30');
      expect(payments.single.amountMinorUnits, 2500);
      expect(payments.single.appliedAmountMinorUnits, 2500);
    });

    test('registra pago inicial parcial y abono posterior', () async {
      await seedBaseCurrency();
      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 10000,
      );

      await repository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 2500,
      );

      expect(await repository.getOutstandingBalance(saleId), 7500);

      await repository.registerPayment(
        saleId: saleId,
        amountMinorUnits: 2500,
        currencyCode: 'CUP',
        paymentDate: date.add(const Duration(days: 5)),
        paymentMethod: 'cash',
      );

      final summary = await repository.getPaymentSummary(saleId);

      expect(summary.paidMinorUnits, 5000);
      expect(summary.balanceMinorUnits, 5000);
      expect(summary.status, SalePaymentStatus.partial);
    });

    test('convierte un abono en moneda extranjera y guarda su tasa', () async {
      await seedBaseCurrency();
      await seedForeignCurrency();

      await seedExchangeRate(
        currencyCode: 'USD',
        rate: '25',
        effectiveAt: date,
      );

      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 10000,
      );

      await repository.confirmSale(saleId: saleId);

      await repository.registerPayment(
        saleId: saleId,
        amountMinorUnits: 200,
        currencyCode: 'USD',
        paymentDate: date.add(const Duration(days: 5)),
        paymentMethod: 'cash',
      );

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      expect(payments.single.amountMinorUnits, 200);
      expect(payments.single.currencyCode, 'USD');
      expect(payments.single.exchangeRateToBaseSnapshot, '25');
      expect(payments.single.appliedAmountMinorUnits, 5000);

      final summary = await repository.getPaymentSummary(saleId);

      expect(summary.paidMinorUnits, 5000);
      expect(summary.balanceMinorUnits, 5000);
    });

    test(
      'permite abonar una venta aunque su moneda original esté inactiva',
      () async {
        await seedBaseCurrency();
        await seedForeignCurrency();

        await seedExchangeRate(
          currencyCode: 'USD',
          rate: '25',
          effectiveAt: date,
        );

        final productId = await seedProduct(trackInventory: false);

        final saleId = await repository.createDraft(
          customerId: await seedCustomer(),
          saleDate: date,
          currencyCode: 'USD',
          paymentType: SalePaymentType.credit,
        );

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 10000,
        );

        await repository.confirmSale(saleId: saleId);

        await CurrencyRepository(db).setActive('USD', false);

        final paymentId = await repository.registerPayment(
          saleId: saleId,
          amountMinorUnits: 2500,
          currencyCode: 'CUP',
          paymentDate: date.add(const Duration(days: 5)),
          paymentMethod: 'cash',
        );

        final payments = await repository.getPayments(saleId);

        expect(payments, hasLength(1));
        expect(payments.single.id, paymentId);
        expect(payments.single.currencyCode, 'CUP');
        expect(payments.single.appliedAmountMinorUnits, 100);
        expect(await repository.getOutstandingBalance(saleId), 9900);

        await expectLater(
          repository.registerPayment(
            saleId: saleId,
            amountMinorUnits: 100,
            currencyCode: 'USD',
            paymentDate: date.add(const Duration(days: 5)),
            paymentMethod: 'cash',
          ),
          throwsA(isA<StateError>()),
        );

        expect(await repository.getPayments(saleId), hasLength(1));
      },
    );

    test('rechaza pago extranjero si no existe tasa histórica', () async {
      await seedBaseCurrency();
      await seedForeignCurrency();

      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 10000,
      );

      await repository.confirmSale(saleId: saleId);

      await expectLater(
        repository.registerPayment(
          saleId: saleId,
          amountMinorUnits: 200,
          currencyCode: 'USD',
          paymentDate: date.add(const Duration(days: 5)),
          paymentMethod: 'cash',
        ),
        throwsA(isA<StateError>()),
      );

      expect(await repository.getPayments(saleId), isEmpty);
      expect(await repository.getOutstandingBalance(saleId), 10000);
    });

    test('rechaza abono que supera el saldo pendiente', () async {
      await seedBaseCurrency();
      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 1000,
      );

      await repository.confirmSale(saleId: saleId);

      await expectLater(
        repository.registerPayment(
          saleId: saleId,
          amountMinorUnits: 1001,
          currencyCode: 'CUP',
          paymentDate: date,
          paymentMethod: 'cash',
        ),
        throwsArgumentError,
      );

      expect(await repository.getPayments(saleId), isEmpty);
    });

    test('rechaza un segundo abono que supera el saldo restante y conserva el primero', () async {
      await seedBaseCurrency();

      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 1000,
      );

      await repository.confirmSale(saleId: saleId);

      final firstPaymentId = await repository.registerPayment(
        saleId: saleId,
        amountMinorUnits: 600,
        currencyCode: 'CUP',
        paymentDate: date,
        paymentMethod: 'cash',
      );

      await expectLater(
        repository.registerPayment(
          saleId: saleId,
          amountMinorUnits: 401,
          currencyCode: 'CUP',
          paymentDate: date.add(const Duration(days: 1)),
          paymentMethod: 'cash',
        ),
        throwsArgumentError,
      );

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      expect(payments.single.id, firstPaymentId);
      expect(payments.single.amountMinorUnits, 600);
      expect(payments.single.appliedAmountMinorUnits, 600);

      expect(await repository.getOutstandingBalance(saleId), 400);
    });

    test(
      'revierte el registro del pago si SQLite rechaza su inserción',
      () async {
        await seedBaseCurrency();

        final productId = await seedProduct(trackInventory: false);
        final saleId = await draft(customerId: await seedCustomer());

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 10000,
        );

        await repository.confirmSale(saleId: saleId);

        expect(await repository.getPayments(saleId), isEmpty);
        expect(await repository.getPaidAmount(saleId), 0);
        expect(await repository.getOutstandingBalance(saleId), 10000);

        await db.customStatement('''
          CREATE TRIGGER force_payment_insert_failure
          BEFORE INSERT ON sale_payments
          BEGIN
            SELECT RAISE(ABORT, 'forced payment insert failure');
          END;
        ''');

        await expectLater(
          repository.registerPayment(
            saleId: saleId,
            amountMinorUnits: 2500,
            currencyCode: 'CUP',
            paymentDate: date.add(const Duration(days: 1)),
            paymentMethod: 'cash',
          ),
          throwsA(anything),
        );

        expect(await repository.getPayments(saleId), isEmpty);
        expect(await repository.getPaidAmount(saleId), 0);
        expect(await repository.getOutstandingBalance(saleId), 10000);
      },
    );

    test('los pagos registrados son inmutables mediante SQL directo', () async {
      await seedBaseCurrency();

      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 1000,
      );

      await repository.confirmSale(saleId: saleId);

      final paymentId = await repository.registerPayment(
        saleId: saleId,
        amountMinorUnits: 600,
        currencyCode: 'CUP',
        paymentDate: date,
        paymentMethod: 'cash',
      );

      await expectLater(
        db.customStatement(
          "UPDATE sale_payments SET amount_minor_units = 500 "
          "WHERE id = '$paymentId'",
        ),
        throwsA(anything),
      );

      await expectLater(
        db.customStatement("DELETE FROM sale_payments WHERE id = '$paymentId'"),
        throwsA(anything),
      );

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      expect(payments.single.id, paymentId);
      expect(payments.single.amountMinorUnits, 600);
      expect(payments.single.appliedAmountMinorUnits, 600);
      expect(await repository.getOutstandingBalance(saleId), 400);
    });

    test('no permite modificar detalles después de confirmar', () async {
      await seedBaseCurrency();
      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 1000,
      );

      await repository.confirmSale(saleId: saleId);

      await expectLater(
        repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 1000,
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('SalesRepository - cancelación', () {
    test(
      'cancela venta, repone inventario y conserva pagos históricos',
      () async {
        await seedBaseCurrency();

        final productId = await seedProduct();
        await seedStock(productId, 5000);

        final saleId = await draft(customerId: await seedCustomer());

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 2000,
          unitPriceMinorUnits: 10000,
        );

        await repository.confirmSale(
          saleId: saleId,
          initialPaymentMinorUnits: 2500,
        );

        final details = await repository.getDetails(saleId);
        final originalMovementId = details.single.inventoryMovementId!;

        await repository.cancelSale(
          saleId: saleId,
          reason: '  Cancelación solicitada por el cliente  ',
        );

        final sale = await repository.findById(saleId);

        expect(sale!.status, 'cancelled');
        expect(sale.cancelledAt, isNotNull);
        expect(
          sale.cancellationReason,
          'Cancelación solicitada por el cliente',
        );

        final balance = await (db.select(
          db.inventoryBalances,
        )..where((row) => row.productId.equals(productId))).getSingle();

        expect(balance.quantityMilliUnits, 5000);

        final movements = await (db.select(
          db.inventoryMovements,
        )..where((row) => row.productId.equals(productId))).get();

        expect(movements, hasLength(3));

        final original = movements.singleWhere(
          (row) => row.id == originalMovementId,
        );

        final correction = movements.singleWhere(
          (row) => row.correctionOfId == originalMovementId,
        );

        expect(original.movementType, 'exit');
        expect(correction.movementType, 'entry');
        expect(correction.quantityMilliUnits, 2000);
        expect(correction.reason, 'Cancelación solicitada por el cliente');

        final payments = await repository.getPayments(saleId);

        expect(payments, hasLength(1));
        expect(payments.single.amountMinorUnits, 2500);

        // La venta cancelada conserva el historial de cobros, pero no mantiene
        // una deuda comercial pendiente.
        final paymentSummary = await repository.getPaymentSummary(saleId);

        expect(paymentSummary.totalMinorUnits, 20000);
        expect(paymentSummary.paidMinorUnits, 2500);
        expect(paymentSummary.balanceMinorUnits, 0);
        expect(paymentSummary.status, SalePaymentStatus.cancelled);

        await expectLater(
          repository.registerPayment(
            saleId: saleId,
            amountMinorUnits: 1000,
            currencyCode: 'CUP',
            paymentDate: date,
            paymentMethod: 'cash',
          ),
          throwsA(isA<StateError>()),
        );

        await expectLater(
          repository.cancelSale(saleId: saleId, reason: 'Segundo intento'),
          throwsA(isA<StateError>()),
        );

        expect(await repository.getPayments(saleId), hasLength(1));
      },
    );

    test(
      'revierte todas las compensaciones si falla una cancelación parcial',
      () async {
        await seedBaseCurrency();

        final firstProductId = await seedProduct();
        await seedStock(firstProductId, 5000);

        const secondProductId = 'product-2';

        await db
            .into(db.products)
            .insert(
              ProductsCompanion.insert(
                id: secondProductId,
                sku: 'SKU-002',
                name: 'Segundo producto de prueba',
                trackInventory: const Value(true),
              ),
            );

        await db
            .into(db.inventoryMovements)
            .insert(
              InventoryMovementsCompanion.insert(
                id: 'opening-stock-2',
                productId: secondProductId,
                movementType: 'entry',
                quantityMilliUnits: 5000,
                reason: 'Existencia inicial',
              ),
            );

        final saleId = await draft(customerId: await seedCustomer());

        await repository.addDetail(
          saleId: saleId,
          productId: firstProductId,
          quantityMilliUnits: 2000,
          unitPriceMinorUnits: 10000,
        );

        await repository.addDetail(
          saleId: saleId,
          productId: secondProductId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 15000,
        );

        await repository.confirmSale(saleId: saleId);

        final details = await repository.getDetails(saleId);
        expect(details, hasLength(2));

        final failingMovementId = details.last.inventoryMovementId!;

        final movementsBefore = await (db.select(db.inventoryMovements)).get();

        final firstBalanceBefore = await (db.select(
          db.inventoryBalances,
        )..where((row) => row.productId.equals(firstProductId))).getSingle();

        final secondBalanceBefore = await (db.select(
          db.inventoryBalances,
        )..where((row) => row.productId.equals(secondProductId))).getSingle();

        await db.customStatement('''
          CREATE TRIGGER fail_sale_cancellation_test
          BEFORE INSERT ON inventory_movements
          WHEN NEW.correction_of_id = '$failingMovementId'
          BEGIN
            SELECT RAISE(ABORT, 'Fallo controlado de cancelación');
          END
        ''');

        try {
          await expectLater(
            repository.cancelSale(
              saleId: saleId,
              reason: 'Cancelación de prueba',
            ),
            throwsA(isA<Exception>()),
          );
        } finally {
          await db.customStatement(
            'DROP TRIGGER IF EXISTS fail_sale_cancellation_test',
          );
        }

        final sale = await repository.findById(saleId);

        expect(sale!.status, 'confirmed');
        expect(sale.cancelledAt, isNull);
        expect(sale.cancellationReason, isNull);

        final movementsAfter = await (db.select(db.inventoryMovements)).get();

        expect(movementsAfter, hasLength(movementsBefore.length));

        expect(
          movementsAfter.where((row) => row.correctionOfId != null),
          isEmpty,
        );

        final firstBalanceAfter = await (db.select(
          db.inventoryBalances,
        )..where((row) => row.productId.equals(firstProductId))).getSingle();

        final secondBalanceAfter = await (db.select(
          db.inventoryBalances,
        )..where((row) => row.productId.equals(secondProductId))).getSingle();

        expect(
          firstBalanceAfter.quantityMilliUnits,
          firstBalanceBefore.quantityMilliUnits,
        );

        expect(
          secondBalanceAfter.quantityMilliUnits,
          secondBalanceBefore.quantityMilliUnits,
        );

        expect(await repository.getPayments(saleId), isEmpty);
      },
    );
  });

  group('SalesRepository - devoluciones', () {
    test(
      'revierte la transacción cuando SQLite rechaza insertar una devolución',
      () async {
        final saleId = await createCancelledSale();

        final balanceBefore = await repository.getRefundableBalance(saleId);
        expect(balanceBefore, 10000);
        expect(await repository.getRefundedAmount(saleId), 0);
        expect(await repository.getRefunds(saleId), isEmpty);

        // Fuerza un error justo al insertar la devolución.
        await db.customStatement('''
      CREATE TRIGGER force_refund_insert_failure
      BEFORE INSERT ON sale_refunds
      BEGIN
        SELECT RAISE(ABORT, 'forced refund insert failure');
      END;
    ''');

        await expectLater(
          repository.registerRefund(
            saleId: saleId,
            amountMinorUnits: 2500,
            currencyCode: 'CUP',
            refundDate: date,
            refundMethod: 'cash',
          ),
          throwsA(
            predicate(
              (error) =>
                  error.toString().contains('forced refund insert failure'),
            ),
          ),
        );

        // La transacción debe haber dejado intacto el estado anterior.
        expect(await repository.getRefunds(saleId), isEmpty);
        expect(await repository.getRefundedAmount(saleId), 0);
        expect(await repository.getRefundableBalance(saleId), balanceBefore);
      },
    );
    test(
      'registra una devolución parcial y conserva los pagos históricos',
      () async {
        final saleId = await createCancelledSale();

        final refundId = await repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 3000,
          currencyCode: 'CUP',
          refundDate: date.add(const Duration(days: 2)),
          refundMethod: 'cash',
          reference: 'REF-001',
          notes: 'Primera devolución parcial',
        );

        final refunds = await repository.getRefunds(saleId);
        final payments = await repository.getPayments(saleId);

        expect(refunds, hasLength(1));
        expect(refunds.single.id, refundId);
        expect(refunds.single.amountMinorUnits, 3000);
        expect(refunds.single.appliedAmountMinorUnits, 3000);
        expect(refunds.single.currencyCode, 'CUP');
        expect(refunds.single.refundMethod, 'cash');

        expect(payments, hasLength(1));
        expect(payments.single.amountMinorUnits, 10000);

        expect(await repository.getRefundedAmount(saleId), 3000);
        expect(await repository.getRefundableBalance(saleId), 7000);

        // La cancelación elimina la deuda comercial, no el historial de pagos.
        expect(await repository.getOutstandingBalance(saleId), 0);
      },
    );

    test(
      'permite completar la devolución mediante varias operaciones parciales',
      () async {
        final saleId = await createCancelledSale();

        await repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 4000,
          currencyCode: 'CUP',
          refundDate: date,
          refundMethod: 'cash',
        );

        await repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 6000,
          currencyCode: 'CUP',
          refundDate: date.add(const Duration(days: 1)),
          refundMethod: 'transfer',
        );

        expect(await repository.getRefunds(saleId), hasLength(2));
        expect(await repository.getRefundedAmount(saleId), 10000);
        expect(await repository.getRefundableBalance(saleId), 0);
      },
    );

    test('rechaza una devolución que supera el dinero recibido pendiente de devolver', () async {
      final saleId = await createCancelledSale();

      await repository.registerRefund(
        saleId: saleId,
        amountMinorUnits: 7000,
        currencyCode: 'CUP',
        refundDate: date,
        refundMethod: 'cash',
      );

      await expectLater(
        repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 3001,
          currencyCode: 'CUP',
          refundDate: date,
          refundMethod: 'cash',
        ),
        throwsA(isA<StateError>()),
      );

      expect(await repository.getRefunds(saleId), hasLength(1));
      expect(await repository.getRefundedAmount(saleId), 7000);
      expect(await repository.getRefundableBalance(saleId), 3000);
    });

    test('no permite devolver una venta que no está cancelada', () async {
      await seedBaseCurrency();

      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 10000,
      );

      await repository.confirmSale(saleId: saleId);

      await expectLater(
        repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 1000,
          currencyCode: 'CUP',
          refundDate: date,
          refundMethod: 'cash',
        ),
        throwsA(isA<StateError>()),
      );

      expect(await repository.getRefunds(saleId), isEmpty);
    });

    test('rechaza importes y métodos de devolución inválidos', () async {
      final saleId = await createCancelledSale();

      await expectLater(
        repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 0,
          currencyCode: 'CUP',
          refundDate: date,
          refundMethod: 'cash',
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: -100,
          currencyCode: 'CUP',
          refundDate: date,
          refundMethod: 'cash',
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 100,
          currencyCode: 'CUP',
          refundDate: date,
          refundMethod: '   ',
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 100,
          currencyCode: 'CUP',
          refundDate: date,
          refundMethod: 'm' * 41,
        ),
        throwsArgumentError,
      );

      expect(await repository.getRefunds(saleId), isEmpty);
    });

    test(
      'convierte una devolución extranjera y guarda la tasa de su fecha',
      () async {
        await seedBaseCurrency();
        await seedForeignCurrency();

        await seedExchangeRate(
          currencyCode: 'USD',
          rate: '25',
          effectiveAt: date,
        );

        final productId = await seedProduct(trackInventory: false);
        final saleId = await draft(customerId: await seedCustomer());

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 10000,
        );

        await repository.confirmSale(
          saleId: saleId,
          initialPaymentMinorUnits: 10000,
        );

        await repository.cancelSale(
          saleId: saleId,
          reason: 'Cancelación para probar conversión',
        );

        final refundId = await repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 200,
          currencyCode: 'USD',
          refundDate: date,
          refundMethod: 'cash',
        );

        final refunds = await repository.getRefunds(saleId);

        expect(refunds, hasLength(1));
        expect(refunds.single.id, refundId);
        expect(refunds.single.amountMinorUnits, 200);
        expect(refunds.single.currencyCode, 'USD');
        expect(refunds.single.exchangeRateToBaseSnapshot, '25');
        expect(refunds.single.appliedAmountMinorUnits, 5000);

        expect(await repository.getRefundableBalance(saleId), 5000);
      },
    );

    test(
      'rechaza una devolución extranjera si no existe tasa histórica',
      () async {
        await seedBaseCurrency();
        await seedForeignCurrency();

        final productId = await seedProduct(trackInventory: false);
        final saleId = await draft(customerId: await seedCustomer());

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 10000,
        );

        await repository.confirmSale(
          saleId: saleId,
          initialPaymentMinorUnits: 10000,
        );

        await repository.cancelSale(
          saleId: saleId,
          reason: 'Cancelación para probar tasa inexistente',
        );

        await expectLater(
          repository.registerRefund(
            saleId: saleId,
            amountMinorUnits: 200,
            currencyCode: 'USD',
            refundDate: date.add(const Duration(days: 5)),
            refundMethod: 'cash',
          ),
          throwsA(isA<StateError>()),
        );

        expect(await repository.getRefunds(saleId), isEmpty);
        expect(await repository.getRefundableBalance(saleId), 10000);
      },
    );

    test(
      'no permite usar una moneda inactiva para una nueva devolución',
      () async {
        await seedBaseCurrency();
        await seedForeignCurrency();

        await seedExchangeRate(
          currencyCode: 'USD',
          rate: '25',
          effectiveAt: date,
        );

        final productId = await seedProduct(trackInventory: false);
        final saleId = await draft(customerId: await seedCustomer());

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 10000,
        );

        await repository.confirmSale(
          saleId: saleId,
          initialPaymentMinorUnits: 10000,
        );

        await repository.cancelSale(
          saleId: saleId,
          reason: 'Cancelación para probar moneda inactiva',
        );

        await CurrencyRepository(db).setActive('USD', false);

        await expectLater(
          repository.registerRefund(
            saleId: saleId,
            amountMinorUnits: 100,
            currencyCode: 'USD',
            refundDate: date,
            refundMethod: 'cash',
          ),
          throwsA(isA<StateError>()),
        );

        expect(await repository.getRefunds(saleId), isEmpty);
      },
    );

    test('las devoluciones registradas son inmutables', () async {
      final saleId = await createCancelledSale();

      final refundId = await repository.registerRefund(
        saleId: saleId,
        amountMinorUnits: 2000,
        currencyCode: 'CUP',
        refundDate: date,
        refundMethod: 'cash',
      );

      await expectLater(
        db.customStatement(
          "UPDATE sale_refunds SET amount_minor_units = 1000 "
          "WHERE id = '$refundId'",
        ),
        throwsA(anything),
      );

      await expectLater(
        db.customStatement("DELETE FROM sale_refunds WHERE id = '$refundId'"),
        throwsA(anything),
      );

      expect(await repository.getRefunds(saleId), hasLength(1));
      expect(await repository.getRefundedAmount(saleId), 2000);
    });
  });

  test(
    'convierte correctamente un abono en una moneda sin decimales',
    () async {
      await seedBaseCurrency();
      await seedForeignCurrency(code: 'JPY', decimalDigits: 0);

      await seedExchangeRate(
        currencyCode: 'JPY',
        rate: '25',
        effectiveAt: date,
      );

      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 10000,
      );

      await repository.confirmSale(saleId: saleId);

      await repository.registerPayment(
        saleId: saleId,
        amountMinorUnits: 1,
        currencyCode: 'JPY',
        paymentDate: date,
        paymentMethod: 'cash',
      );

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      expect(payments.single.amountMinorUnits, 1);
      expect(payments.single.currencyCode, 'JPY');
      expect(payments.single.appliedAmountMinorUnits, 2500);
    },
  );

  test(
    'convierte correctamente un abono en una moneda con tres decimales',
    () async {
      await seedBaseCurrency();
      await seedForeignCurrency(code: 'KWD', decimalDigits: 3);

      await seedExchangeRate(
        currencyCode: 'KWD',
        rate: '25',
        effectiveAt: date,
      );

      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(customerId: await seedCustomer());

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 10000,
      );

      await repository.confirmSale(saleId: saleId);

      await repository.registerPayment(
        saleId: saleId,
        amountMinorUnits: 1000,
        currencyCode: 'KWD',
        paymentDate: date,
        paymentMethod: 'cash',
      );

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      expect(payments.single.amountMinorUnits, 1000);
      expect(payments.single.currencyCode, 'KWD');
      expect(payments.single.appliedAmountMinorUnits, 2500);
    },
  );

  test(
    'redondea HALF_UP al convertir un abono entre monedas extranjeras',
    () async {
      await seedBaseCurrency();
      await seedForeignCurrency(code: 'USD');
      await seedForeignCurrency(code: 'EUR');

      await seedExchangeRate(currencyCode: 'USD', rate: '2', effectiveAt: date);

      await seedExchangeRate(currencyCode: 'EUR', rate: '3', effectiveAt: date);

      final productId = await seedProduct(trackInventory: false);
      final saleId = await draft(
        customerId: await seedCustomer(),
        currencyCode: 'USD',
      );

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 100,
      );

      await repository.confirmSale(saleId: saleId);

      await repository.registerPayment(
        saleId: saleId,
        amountMinorUnits: 1,
        currencyCode: 'EUR',
        paymentDate: date,
        paymentMethod: 'cash',
      );

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      expect(payments.single.amountMinorUnits, 1);
      expect(payments.single.currencyCode, 'EUR');
      expect(payments.single.exchangeRateToBaseSnapshot, '3');
      expect(payments.single.appliedAmountMinorUnits, 2);
    },
  );
}
