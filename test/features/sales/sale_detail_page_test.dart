import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gestion_comercial/app/theme/app_theme.dart';
import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/core/providers/database_provider.dart';
import 'package:gestion_comercial/features/inventory/data/inventory_repository.dart';
import 'package:gestion_comercial/features/sales/data/sales_repository.dart';
import 'package:gestion_comercial/features/sales/domain/sale_payment_service.dart';
import 'package:gestion_comercial/features/sales/presentation/sale_detail_page.dart';

void main() {
  late AppDatabase database;
  late SalesRepository repository;
  late GoRouter router;
  late ProviderContainer container;
  late String saleId;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = SalesRepository(
      database,
      inventoryMovementCorrection: InventoryRepository(database),
    );

    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );

    router = GoRouter(
      initialLocation: '/sales/detail',
      routes: [
        GoRoute(
          path: '/sales/detail',
          builder: (context, state) => SaleDetailPage(saleId: saleId),
        ),
        GoRoute(
          path: '/sales',
          builder: (context, state) =>
              const Scaffold(body: Text('Lista de ventas')),
        ),
      ],
    );
  });

  Future<void> seedSale() async {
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

    await database
        .into(database.customers)
        .insert(
          CustomersCompanion.insert(
            id: 'customer-widget-test',
            customerType: 'individual',
            name: 'Cliente de prueba',
          ),
        );

    await database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: 'product-widget-test',
            sku: 'SKU-WIDGET',
            name: 'Producto de prueba',
          ),
        );

    await database
        .into(database.inventoryMovements)
        .insert(
          InventoryMovementsCompanion.insert(
            id: 'opening-widget-test',
            productId: 'product-widget-test',
            movementType: 'entry',
            quantityMilliUnits: 5000,
            reason: 'Existencia inicial',
          ),
        );

    saleId = await repository.createDraft(
      customerId: 'customer-widget-test',
      saleDate: DateTime(2026, 1, 15),
      currencyCode: 'CUP',
      paymentType: SalePaymentType.credit,
    );

    await repository.addDetail(
      saleId: saleId,
      productId: 'product-widget-test',
      quantityMilliUnits: 2000,
      unitPriceMinorUnits: 10000,
    );

    await repository.confirmSale(
      saleId: saleId,
      initialPaymentMinorUnits: 2500,
    );
  }

  Future<void> pumpUi(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> pumpTestApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );

    await pumpUi(tester);
  }

  Future<void> disposeTestApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    router.dispose();

    await tester.runAsync(() async {
      container.dispose();
      await database.close().timeout(const Duration(seconds: 10));
    });

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  }

  testWidgets('permite cancelar una venta confirmada y conserva sus pagos', (
    tester,
  ) async {
    await seedSale();
    await pumpTestApp(tester);

    try {
      expect(find.text('Detalle de venta'), findsOneWidget);
      expect(find.text('Cancelar venta'), findsOneWidget);

      final cancelButton = find.text('Cancelar venta');

      await tester.ensureVisible(cancelButton);
      await tester.tap(cancelButton);
      await pumpUi(tester);

      expect(find.text('Motivo de cancelación'), findsOneWidget);

      final confirmButton = find.widgetWithText(
        FilledButton,
        'Confirmar cancelación',
      );

      expect(confirmButton, findsOneWidget);
      expect(tester.widget<FilledButton>(confirmButton).onPressed, isNull);

      await tester.enterText(
        find.byType(TextField),
        'Cancelación solicitada por el cliente',
      );

      await pumpUi(tester);

      expect(tester.widget<FilledButton>(confirmButton).onPressed, isNotNull);

      await tester.tap(confirmButton);
      await pumpUi(tester);
      await pumpUi(tester);

      final sale = await repository.findById(saleId);

      expect(sale, isNotNull);
      expect(sale!.status, 'cancelled');
      expect(sale.cancelledAt, isNotNull);
      expect(sale.cancellationReason, 'Cancelación solicitada por el cliente');

      final balance =
          await (database.select(database.inventoryBalances)
                ..where((row) => row.productId.equals('product-widget-test')))
              .getSingle();

      expect(balance.quantityMilliUnits, 5000);

      final payments = await repository.getPayments(saleId);

      expect(payments, hasLength(1));
      expect(payments.single.appliedAmountMinorUnits, 2500);

      await pumpUi(tester);

      expect(find.text('Cancelar venta'), findsNothing);
      expect(find.text('Registrar abono'), findsNothing);
    } finally {
      await disposeTestApp(tester);
    }
  });

  testWidgets('registra devoluciones parciales y completas desde el detalle', (
    tester,
  ) async {
    await seedSale();

    await repository.cancelSale(
      saleId: saleId,
      reason: 'Cancelación para probar devoluciones',
    );

    await pumpTestApp(tester);

    try {
      expect(find.text('Registrar devolución'), findsOneWidget);
      expect(find.text('Devoluciones registradas'), findsNothing);
      expect(find.text('Devolución completada'), findsNothing);

      final refundButton = find.text('Registrar devolución');

      await tester.ensureVisible(refundButton);
      await tester.tap(refundButton);
      await pumpUi(tester);

      expect(find.text('Registrar devolución'), findsNWidgets(3));
      expect(find.text('Moneda de devolución'), findsOneWidget);
      expect(find.text('Importe devuelto (CUP)'), findsOneWidget);
      expect(find.text('Método de devolución'), findsOneWidget);

      final fields = find.byType(TextField);

      expect(fields, findsNWidgets(4));

      await tester.enterText(fields.at(0), '10.00');
      await tester.enterText(fields.at(2), 'REF-WIDGET-001');

      await pumpUi(tester);

      final submitButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Registrar devolución'),
      );

      expect(submitButton, findsOneWidget);

      await tester.tap(submitButton);
      await pumpUi(tester);
      await pumpUi(tester);

      var refunds = await repository.getRefunds(saleId);

      expect(refunds, hasLength(1));
      expect(refunds.single.amountMinorUnits, 1000);
      expect(refunds.single.appliedAmountMinorUnits, 1000);
      expect(refunds.single.currencyCode, 'CUP');
      expect(refunds.single.refundMethod, 'cash');
      expect(refunds.single.reference, 'REF-WIDGET-001');

      expect(await repository.getRefundedAmount(saleId), 1000);
      expect(await repository.getRefundableBalance(saleId), 1500);

      await pumpUi(tester);

      expect(find.text('Devoluciones registradas'), findsOneWidget);
      expect(find.textContaining('REF-WIDGET-001'), findsOneWidget);
      expect(find.text('Devolución completada'), findsNothing);

      // Esperar a que desaparezca el SnackBar del primer reembolso.
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 500));
      await pumpUi(tester);

      final remainingRefundButton = find.text('Registrar devolución');
      final saleScrollable = find.byType(Scrollable);

      expect(saleScrollable, findsOneWidget);

      await tester.scrollUntilVisible(
        remainingRefundButton,
        200,
        scrollable: saleScrollable,
      );

      await pumpUi(tester);

      expect(remainingRefundButton, findsOneWidget);

      final refundAction = find.ancestor(
        of: remainingRefundButton,
        matching: find.byType(FilledButton),
      );

      expect(refundAction, findsOneWidget);

      await tester.ensureVisible(refundAction);
      await pumpUi(tester);

      // Verificar que el segundo botón realmente recibe los eventos.
      expect(refundAction.hitTestable(), findsOneWidget);

      await tester.tap(refundAction);
      await pumpUi(tester);

      expect(find.byType(AlertDialog), findsOneWidget);

      final secondFields = find.byType(TextField);

      expect(secondFields, findsNWidgets(4));

      await tester.enterText(secondFields.at(0), '15.00');
      await pumpUi(tester);

      final secondSubmitButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Registrar devolución'),
      );

      expect(secondSubmitButton, findsOneWidget);

      await tester.tap(secondSubmitButton);
      await pumpUi(tester);
      await pumpUi(tester);

      refunds = await repository.getRefunds(saleId);

      expect(refunds, hasLength(2));

      expect(
        refunds.fold<int>(
          0,
          (total, refund) => total + refund.appliedAmountMinorUnits,
        ),
        2500,
      );

      expect(await repository.getRefundedAmount(saleId), 2500);
      expect(await repository.getRefundableBalance(saleId), 0);

      // Dar tiempo a los streams de Drift y Riverpod para actualizar
      // todos los valores observados por la pantalla.
      await pumpUi(tester);
      await pumpUi(tester);

      expect(find.text('Devoluciones registradas'), findsOneWidget);
      expect(find.text('Registrar devolución'), findsNothing);

      // La tarjeta está al final del ListView y puede no haberse construido
      // todavía.
      await tester.scrollUntilVisible(
        find.text('Devolución completada'),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      await pumpUi(tester);

      expect(find.text('Devolución completada'), findsOneWidget);
    } finally {
      await disposeTestApp(tester);
    }
  });

  testWidgets('no permite registrar devoluciones en una venta confirmada', (
    tester,
  ) async {
    await seedSale();
    await pumpTestApp(tester);

    try {
      final sale = await repository.findById(saleId);

      expect(sale, isNotNull);
      expect(sale!.status, 'confirmed');

      expect(find.text('Cancelar venta'), findsOneWidget);
      expect(find.text('Registrar abono'), findsOneWidget);
      expect(find.text('Registrar devolución'), findsNothing);
      expect(find.text('Devolución completada'), findsNothing);
    } finally {
      await disposeTestApp(tester);
    }
  });

  testWidgets('reinicia el importe al cambiar la moneda de devolución', (
    tester,
  ) async {
    await seedSale();

    // JPY no utiliza decimales. Se inserta solo para este test y no se
    // modifica la preparación compartida de las demás pruebas.
    await database
        .into(database.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: 'JPY',
            name: 'Yen japonés',
            symbol: 'JPY',
            decimalDigits: const Value(0),
          ),
        );

    await repository.cancelSale(
      saleId: saleId,
      reason: 'Cancelación para probar cambio de moneda',
    );

    await pumpTestApp(tester);

    try {
      final refundButton = find.text('Registrar devolución');

      await tester.ensureVisible(refundButton);
      await tester.tap(refundButton);
      await pumpUi(tester);

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(4));

      // Introducir un importe en CUP.
      await tester.enterText(fields.at(0), '12.50');
      await pumpUi(tester);

      expect(tester.widget<TextField>(fields.at(0)).controller!.text, '12.50');

      // Cambiar a JPY, que no utiliza decimales.
      final currencySelector = find.byType(DropdownButtonFormField<String>);

      expect(currencySelector, findsOneWidget);

      await tester.tap(currencySelector);
      await pumpUi(tester);

      final jpyOption = find.text('JPY · Yen japonés').last;
      expect(jpyOption, findsOneWidget);

      await tester.tap(jpyOption);
      await pumpUi(tester);

      // El importe anterior no debe reinterpretarse en JPY.
      expect(tester.widget<TextField>(fields.at(0)).controller!.text, '0');

      expect(find.text('Importe devuelto (JPY)'), findsOneWidget);

      // Cerrar sin registrar una devolución.
      final cancelButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextButton, 'Cancelar'),
      );

      expect(cancelButton, findsOneWidget);

      await tester.tap(cancelButton);
      await pumpUi(tester);

      expect(await repository.getRefunds(saleId), isEmpty);
    } finally {
      await disposeTestApp(tester);
    }
  });
}
