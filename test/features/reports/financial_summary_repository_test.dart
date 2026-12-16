
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/purchases/data/purchase_repository.dart';
import 'package:gestion_comercial/features/purchases/data/supplier_payment_repository.dart';
import 'package:gestion_comercial/features/reports/data/financial_summary_repository.dart';
import 'package:gestion_comercial/features/inventory/data/inventory_repository.dart';
import 'package:gestion_comercial/features/sales/data/sales_repository.dart';
import 'package:gestion_comercial/features/sales/domain/sale_payment_service.dart';
import 'package:gestion_comercial/features/settings/data/exchange_rate_repository.dart';
import 'package:gestion_comercial/features/suppliers/data/supplier_repository.dart';

void main() {
  late AppDatabase database;
  late FinancialSummaryRepository summaryRepository;
  late SalesRepository salesRepository;
  late PurchaseRepository purchaseRepository;
  late SupplierPaymentRepository supplierPaymentRepository;
  late SupplierRepository supplierRepository;
  late ExchangeRateRepository exchangeRateRepository;

  final startDate = DateTime(2026, 1, 15);
  final endDate = DateTime(2026, 1, 15);

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());

    summaryRepository = FinancialSummaryRepository(database);
    salesRepository = SalesRepository(
      database,
      inventoryMovementCorrection: InventoryRepository(database),
    );
    purchaseRepository = PurchaseRepository(database);
    supplierRepository = SupplierRepository(database);
    exchangeRateRepository = ExchangeRateRepository(database);
    supplierPaymentRepository = SupplierPaymentRepository(
      database,
      exchangeRateRepository: exchangeRateRepository,
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> insertBaseCurrency() async {
    await database
        .into(database.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: 'CUP',
            name: 'Peso cubano',
            symbol: 'CUP',
            isBase: const Value(true),
          ),
        );
  }

  Future<String> createCustomer() async {
    const id = 'customer-1';

    await database
        .into(database.customers)
        .insert(
          CustomersCompanion.insert(
            id: id,
            customerType: 'individual',
            name: 'Cliente de prueba',
          ),
        );

    return id;
  }

  Future<String> createProduct() async {
    const id = 'product-1';

    await database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: id,
            sku: 'SKU-001',
            name: 'Producto de prueba',
            unit: const Value('unidad'),
            trackInventory: const Value(false),
          ),
        );

    return id;
  }

  Future<String> createSale({
    int totalMinorUnits = 10000,
    int initialPaymentMinorUnits = 4000,
    DateTime? saleDate,
    DateTime? paymentDate,
  }) async {
    final productId = await createProduct();
    final customerId = await createCustomer();

    final saleId = await salesRepository.createDraft(
      customerId: customerId,
      saleDate: saleDate ?? startDate,
      currencyCode: 'CUP',
      paymentType: SalePaymentType.credit,
    );

    await salesRepository.addDetail(
      saleId: saleId,
      productId: productId,
      quantityMilliUnits: 1000,
      unitPriceMinorUnits: totalMinorUnits,
    );

    await salesRepository.confirmSale(
      saleId: saleId,
      initialPaymentMinorUnits: initialPaymentMinorUnits,
      paymentDate: paymentDate ?? startDate,
    );

    return saleId;
  }

  Future<String> createPurchase({
    int totalMinorUnits = 10000,
  }) async {
    final supplierId = await supplierRepository.createSupplier(
      name: 'Proveedor de prueba',
    );

    final purchaseId = await purchaseRepository.createDraft(
      supplierId: supplierId,
      purchaseDate: startDate,
      currencyCode: 'CUP',
    );

    final productId = await createProduct();

    await purchaseRepository.addDetail(
      purchaseId: purchaseId,
      productId: productId,
      quantityMilliUnits: 1000,
      unitCostMinorUnits: totalMinorUnits,
    );

    await purchaseRepository.confirmPurchase(purchaseId);

    return purchaseId;
  }

  group('FinancialSummaryRepository', () {
    test('rechaza un período cuya fecha inicial es posterior a la final', () async {
      await expectLater(
        summaryRepository.getSummary(
          startDate: DateTime(2026, 1, 16),
          endDate: DateTime(2026, 1, 15),
        ),
        throwsArgumentError,
      );
    });

    test('rechaza la consulta cuando no existe moneda base', () async {
      await expectLater(
        summaryRepository.getSummary(
          startDate: startDate,
          endDate: endDate,
        ),
        throwsStateError,
      );
    });

    test('devuelve un resumen vacío con la moneda base configurada', () async {
      await insertBaseCurrency();

      final summary = await summaryRepository.getSummary(
        startDate: DateTime(2026, 1, 15, 14, 30),
        endDate: DateTime(2026, 1, 15, 22, 45),
      );

      expect(summary.startDate, DateTime(2026, 1, 15));
      expect(summary.endDate, DateTime(2026, 1, 15));

      expect(summary.baseCurrencyCode, 'CUP');
      expect(summary.baseCurrencySymbol, 'CUP');
      expect(summary.baseCurrencyDecimalDigits, 2);

      expect(summary.confirmedSalesCount, 0);
      expect(summary.salesTotalBaseMinorUnits, 0);

      expect(summary.confirmedPurchasesCount, 0);
      expect(summary.purchasesTotalBaseMinorUnits, 0);

      expect(summary.collectionsBaseMinorUnits, 0);
      expect(summary.refundsBaseMinorUnits, 0);
      expect(summary.supplierPaymentsBaseMinorUnits, 0);
      expect(summary.netCashFlowBaseMinorUnits, 0);
    });

    test(
      'incluye las ventas confirmadas y sus cobros dentro del período',
      () async {
        await insertBaseCurrency();

        await createSale(
          totalMinorUnits: 10000,
          initialPaymentMinorUnits: 4000,
          paymentDate: DateTime(2026, 1, 15, 23, 59, 59),
        );

        final summary = await summaryRepository.getSummary(
          startDate: startDate,
          endDate: endDate,
        );

        expect(summary.confirmedSalesCount, 1);
        expect(summary.salesTotalBaseMinorUnits, 10000);
        expect(summary.collectionsBaseMinorUnits, 4000);
      },
    );

    test(
      'incluye el último día completo y excluye cobros del día siguiente',
      () async {
        await insertBaseCurrency();

        final saleId = await createSale(
          totalMinorUnits: 10000,
          initialPaymentMinorUnits: 3000,
          paymentDate: DateTime(2026, 1, 15, 23, 59, 59),
        );

        await salesRepository.registerPayment(
          saleId: saleId,
          amountMinorUnits: 2000,
          currencyCode: 'CUP',
          paymentDate: DateTime(2026, 1, 16),
          paymentMethod: 'cash',
        );

        final summary = await summaryRepository.getSummary(
          startDate: startDate,
          endDate: endDate,
        );

        expect(summary.confirmedSalesCount, 1);
        expect(summary.salesTotalBaseMinorUnits, 10000);
        expect(summary.collectionsBaseMinorUnits, 3000);
      },
    );

    test(
      'conserva los cobros de una venta cancelada e incluye sus devoluciones',
      () async {
        await insertBaseCurrency();

        final saleId = await createSale(
          totalMinorUnits: 10000,
          initialPaymentMinorUnits: 10000,
        );

        await salesRepository.cancelSale(
          saleId: saleId,
          reason: 'Cancelación para prueba del informe',
        );

        await salesRepository.registerRefund(
          saleId: saleId,
          amountMinorUnits: 3000,
          currencyCode: 'CUP',
          refundDate: DateTime(2026, 1, 15, 12),
          refundMethod: 'cash',
          reference: 'REF-001',
          notes: 'Devolución parcial',
        );

        final summary = await summaryRepository.getSummary(
          startDate: startDate,
          endDate: endDate,
        );

        expect(summary.confirmedSalesCount, 0);
        expect(summary.salesTotalBaseMinorUnits, 0);

        expect(summary.collectionsBaseMinorUnits, 10000);
        expect(summary.refundsBaseMinorUnits, 3000);
        expect(summary.netCashFlowBaseMinorUnits, 7000);
      },
    );

    test(
      'incluye compras confirmadas y pagos registrados a proveedores',
      () async {
        await insertBaseCurrency();

        final purchaseId = await createPurchase(
          totalMinorUnits: 15000,
        );

        await supplierPaymentRepository.registerPayment(
          purchaseId: purchaseId,
          amountMinorUnits: 5000,
          currencyCode: 'CUP',
          paymentDate: DateTime(2026, 1, 15, 16),
          paymentMethod: 'cash',
        );

        final summary = await summaryRepository.getSummary(
          startDate: startDate,
          endDate: endDate,
        );

        expect(summary.confirmedPurchasesCount, 1);
        expect(summary.purchasesTotalBaseMinorUnits, 15000);
        expect(summary.supplierPaymentsBaseMinorUnits, 5000);
      },
    );
  });
}
