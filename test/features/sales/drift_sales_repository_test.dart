import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/inventory/data/inventory_repository.dart';
import 'package:gestion_comercial/features/sales/data/drift_sales_repository.dart';
import 'package:gestion_comercial/features/sales/data/sales_repository.dart'
    as legacy;
import 'package:gestion_comercial/features/sales/domain/entities/sale.dart'
    as domain;
import 'package:gestion_comercial/features/sales/domain/entities/sale_detail.dart'
    as domain;
import 'package:gestion_comercial/features/sales/domain/enums/sale_payment_type.dart';
import 'package:gestion_comercial/features/sales/domain/enums/sale_status.dart';

void main() {
  late AppDatabase db;
  late DriftSalesRepository repository;
  final date = DateTime(2026, 1, 15);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final legacyRepository = legacy.SalesRepository(
      db,
      inventoryMovementCorrection: InventoryRepository(db),
    );
    repository = DriftSalesRepository(legacyRepository);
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

  Future<String> seedProduct() async {
    const id = 'product-1';
    await db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            id: id,
            sku: 'SKU-001',
            name: 'Producto de prueba',
            trackInventory: const Value(false),
          ),
        );
    return id;
  }

  Future<String> createDraft() async {
    await seedBaseCurrency();
    return repository.createDraft(
      customerId: await seedCustomer(),
      saleDate: date,
      currencyCode: 'CUP',
      paymentType: SalePaymentType.credit,
    );
  }

  group('DriftSalesRepository - ventas', () {
    test('crea y consulta un borrador como entidad de dominio', () async {
      final id = await createDraft();

      final sale = await repository.findById(id);

      expect(sale, isA<domain.Sale>());
      expect(sale!.id, id);
      expect(sale.paymentType, SalePaymentType.credit);
      expect(sale.status, SaleStatus.draft);
      expect(sale.currencyCode, 'CUP');
      expect(sale.totalMinorUnits, 0);
    });

    test('watchAll emite entidades de dominio', () async {
      final id = await createDraft();

      final sales = await repository.watchAll().first;

      expect(sales, hasLength(1));
      expect(sales.single, isA<domain.Sale>());
      expect(sales.single.id, id);
    });

    test('watchByStatus filtra usando SaleStatus', () async {
      final id = await createDraft();

      final drafts = await repository.watchByStatus(SaleStatus.draft).first;
      final confirmed = await repository
          .watchByStatus(SaleStatus.confirmed)
          .first;

      expect(drafts.map((sale) => sale.id), contains(id));
      expect(confirmed, isEmpty);
    });

    test('findById devuelve null para una venta inexistente', () async {
      expect(await repository.findById('missing'), isNull);
    });
  });

  group('DriftSalesRepository - detalles', () {
    test('convierte detalles y conserva sus snapshots', () async {
      final saleId = await createDraft();
      final productId = await seedProduct();

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 2500,
        unitPriceMinorUnits: 1200,
      );

      final details = await repository.getDetails(saleId);

      expect(details, hasLength(1));
      final detail = details.single;
      expect(detail, isA<domain.SaleDetail>());
      expect(detail.saleId, saleId);
      expect(detail.productId, productId);
      expect(detail.skuSnapshot, 'SKU-001');
      expect(detail.productNameSnapshot, 'Producto de prueba');
      expect(detail.quantityMilliUnits, 2500);
      expect(detail.unitPriceMinorUnits, 1200);
      expect(detail.totalMinorUnits, 3000);
    });

    test('watchDetails emite entidades de dominio', () async {
      final saleId = await createDraft();
      final productId = await seedProduct();

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 5000,
      );

      final details = await repository.watchDetails(saleId).first;

      expect(details, hasLength(1));
      expect(details.single, isA<domain.SaleDetail>());
    });
  });
  group('DriftSalesRepository - pagos', () {
    test('getPayments convierte y conserva los campos del pago', () async {
      final saleId = await createDraft();
      final productId = await seedProduct();

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 5000,
      );

      await repository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 2000,
        paymentDate: date.add(const Duration(days: 2)),
        paymentReference: 'PAY-001',
        paymentNotes: 'Pago inicial de prueba',
      );

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      final payment = payments.single;
      expect(payment.saleId, saleId);
      expect(payment.amountMinorUnits, 2000);
      expect(payment.appliedAmountMinorUnits, 2000);
      expect(payment.currencyCode, 'CUP');
      expect(payment.exchangeRateToBaseSnapshot, '1');
      expect(payment.paymentDate, date.add(const Duration(days: 2)));
      expect(payment.paymentMethod, 'cash');
      expect(payment.reference, 'PAY-001');
      expect(payment.notes, 'Pago inicial de prueba');
    });

    test('watchPayments emite entidades de dominio', () async {
      final saleId = await createDraft();
      final productId = await seedProduct();

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 5000,
      );

      await repository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 1000,
      );

      final payments = await repository.watchPayments(saleId).first;

      expect(payments, hasLength(1));
      expect(payments.single.saleId, saleId);
      expect(payments.single.amountMinorUnits, 1000);
    });
  });

  group('DriftSalesRepository - devoluciones', () {
    test(
      'getRefunds convierte y conserva los campos de la devolución',
      () async {
        final saleId = await createDraft();
        final productId = await seedProduct();

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 5000,
        );

        await repository.confirmSale(
          saleId: saleId,
          initialPaymentMinorUnits: 5000,
        );

        await repository.cancelSale(
          saleId: saleId,
          reason: 'Cancelación para prueba del adaptador',
        );

        final refundDate = date.add(const Duration(days: 2));

        final refundId = await repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 2000,
          currencyCode: 'CUP',
          refundDate: refundDate,
          refundMethod: 'cash',
          reference: 'REF-001',
          notes: 'Devolución parcial de prueba',
        );

        final refunds = await repository.getRefunds(saleId);

        expect(refunds, hasLength(1));
        final refund = refunds.single;
        expect(refund.id, refundId);
        expect(refund.saleId, saleId);
        expect(refund.amountMinorUnits, 2000);
        expect(refund.appliedAmountMinorUnits, 2000);
        expect(refund.currencyCode, 'CUP');
        expect(refund.exchangeRateToBaseSnapshot, '1');
        expect(refund.refundDate, refundDate);
        expect(refund.refundMethod, 'cash');
        expect(refund.reference, 'REF-001');
        expect(refund.notes, 'Devolución parcial de prueba');
      },
    );

    test('watchRefunds emite entidades de dominio', () async {
      final saleId = await createDraft();
      final productId = await seedProduct();

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 5000,
      );

      await repository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 5000,
      );

      await repository.cancelSale(
        saleId: saleId,
        reason: 'Cancelación para prueba del stream',
      );

      await repository.registerRefund(
        saleId: saleId,
        amountMinorUnits: 1000,
        currencyCode: 'CUP',
        refundDate: date,
        refundMethod: 'cash',
      );

      final refunds = await repository.watchRefunds(saleId).first;

      expect(refunds, hasLength(1));
      expect(refunds.single.saleId, saleId);
      expect(refunds.single.amountMinorUnits, 1000);
    });
  });
  group('DriftSalesRepository - pagos', () {
    test('getPayments convierte y conserva los campos del pago', () async {
      final saleId = await createDraft();
      final productId = await seedProduct();

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 5000,
      );

      await repository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 2000,
        paymentDate: date.add(const Duration(days: 2)),
        paymentReference: 'PAY-001',
        paymentNotes: 'Pago inicial de prueba',
      );

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      final payment = payments.single;
      expect(payment.saleId, saleId);
      expect(payment.amountMinorUnits, 2000);
      expect(payment.appliedAmountMinorUnits, 2000);
      expect(payment.currencyCode, 'CUP');
      expect(payment.exchangeRateToBaseSnapshot, '1');
      expect(payment.paymentDate, date.add(const Duration(days: 2)));
      expect(payment.paymentMethod, 'cash');
      expect(payment.reference, 'PAY-001');
      expect(payment.notes, 'Pago inicial de prueba');
    });

    test('watchPayments emite entidades de dominio', () async {
      final saleId = await createDraft();
      final productId = await seedProduct();

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 5000,
      );

      await repository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 1000,
      );

      final payments = await repository.watchPayments(saleId).first;

      expect(payments, hasLength(1));
      expect(payments.single.saleId, saleId);
      expect(payments.single.amountMinorUnits, 1000);
    });
  });

  group('DriftSalesRepository - devoluciones', () {
    test(
      'getRefunds convierte y conserva los campos de la devolución',
      () async {
        final saleId = await createDraft();
        final productId = await seedProduct();

        await repository.addDetail(
          saleId: saleId,
          productId: productId,
          quantityMilliUnits: 1000,
          unitPriceMinorUnits: 5000,
        );

        await repository.confirmSale(
          saleId: saleId,
          initialPaymentMinorUnits: 5000,
        );

        await repository.cancelSale(
          saleId: saleId,
          reason: 'Cancelación para prueba del adaptador',
        );

        final refundDate = date.add(const Duration(days: 2));

        final refundId = await repository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 2000,
          currencyCode: 'CUP',
          refundDate: refundDate,
          refundMethod: 'cash',
          reference: 'REF-001',
          notes: 'Devolución parcial de prueba',
        );

        final refunds = await repository.getRefunds(saleId);

        expect(refunds, hasLength(1));
        final refund = refunds.single;
        expect(refund.id, refundId);
        expect(refund.saleId, saleId);
        expect(refund.amountMinorUnits, 2000);
        expect(refund.appliedAmountMinorUnits, 2000);
        expect(refund.currencyCode, 'CUP');
        expect(refund.exchangeRateToBaseSnapshot, '1');
        expect(refund.refundDate, refundDate);
        expect(refund.refundMethod, 'cash');
        expect(refund.reference, 'REF-001');
        expect(refund.notes, 'Devolución parcial de prueba');
      },
    );

    test('watchRefunds emite entidades de dominio', () async {
      final saleId = await createDraft();
      final productId = await seedProduct();

      await repository.addDetail(
        saleId: saleId,
        productId: productId,
        quantityMilliUnits: 1000,
        unitPriceMinorUnits: 5000,
      );

      await repository.confirmSale(
        saleId: saleId,
        initialPaymentMinorUnits: 5000,
      );

      await repository.cancelSale(
        saleId: saleId,
        reason: 'Cancelación para prueba del stream',
      );

      await repository.registerRefund(
        saleId: saleId,
        amountMinorUnits: 1000,
        currencyCode: 'CUP',
        refundDate: date,
        refundMethod: 'cash',
      );

      final refunds = await repository.watchRefunds(saleId).first;

      expect(refunds, hasLength(1));
      expect(refunds.single.saleId, saleId);
      expect(refunds.single.amountMinorUnits, 1000);
    });
  });
}
