import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gestion_comercial/core/database/app_database.dart' as db;
import 'package:gestion_comercial/features/purchases/domain/entities/purchase.dart'
    as domain_purchase;
import 'package:gestion_comercial/features/purchases/domain/enums/purchase_status.dart';
import 'package:gestion_comercial/features/customers/domain/entities/customer.dart';
import 'package:gestion_comercial/features/customers/domain/enums/customer_type.dart';
import 'package:gestion_comercial/features/customers/presentation/providers/customer_providers.dart';
import 'package:gestion_comercial/features/dashboard/presentation/dashboard_page.dart';
import 'package:gestion_comercial/features/inventory/domain/entities/inventory_stock.dart';
import 'package:gestion_comercial/features/products/domain/entities/product.dart'
    as domain_product;
import 'package:gestion_comercial/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:gestion_comercial/features/products/presentation/providers/product_providers.dart';
import 'package:gestion_comercial/features/purchases/presentation/providers/purchase_providers.dart';
import 'package:gestion_comercial/features/sales/presentation/providers/sales_providers.dart';
import 'package:gestion_comercial/features/suppliers/presentation/providers/supplier_providers.dart';

void main() {
  group('DashboardPage', () {
    testWidgets('muestra los diez indicadores con sus cantidades correctas', (
      tester,
    ) async {
      await _pumpDashboard(
        tester,
        customers: [_customer('C1'), _customer('C2')],
        suppliers: [_supplier('S1'), _supplier('S2'), _supplier('S3')],
        products: [
          _product('P1'),
          _product('P2'),
          _product('P3'),
          _product('P4'),
        ],
        inventory: [
          InventoryStock(product: _domainProduct('I1'), quantityMilliUnits: 0),
          InventoryStock(
            product: _domainProduct('I2'),
            quantityMilliUnits: -1000,
          ),
          InventoryStock(
            product: _domainProduct('I3'),
            quantityMilliUnits: 5000,
          ),
        ],
        sales: [
          _sale('V1', 'confirmed'),
          _sale('V2', 'draft'),
          _sale('V3', 'draft'),
          _sale('V4', 'cancelled'),
          _sale('V5', 'cancelled'),
          _sale('V6', 'cancelled'),
        ],
        purchases: [
          _purchase('C1', 'confirmed'),
          _purchase('C2', 'confirmed'),
          _purchase('C3', 'draft'),
          _purchase('C4', 'cancelled'),
          _purchase('C5', 'cancelled'),
          _purchase('C6', 'cancelled'),
        ],
      );

      await tester.pumpAndSettle();

      expect(find.text('Panel principal'), findsOneWidget);
      expect(
        find.text('Resumen general de la actividad comercial.'),
        findsOneWidget,
      );

      _expectMetric(tester, 'Clientes activos', '2');
      _expectMetric(tester, 'Proveedores activos', '3');
      _expectMetric(tester, 'Productos activos', '4');
      _expectMetric(tester, 'Productos sin existencias', '2');
      _expectMetric(tester, 'Ventas confirmadas', '1');
      _expectMetric(tester, 'Ventas en borrador', '2');
      _expectMetric(tester, 'Compras confirmadas', '2');
      _expectMetric(tester, 'Compras en borrador', '1');
      _expectMetric(tester, 'Ventas canceladas', '3');
      _expectMetric(tester, 'Compras canceladas', '3');
    });

    testWidgets('navega al seleccionar una tarjeta de indicador', (
      tester,
    ) async {
      final router = _createRouter();

      await _pumpDashboard(tester, router: router);
      await tester.pumpAndSettle();

      final metric = find.text('Clientes activos');
      await tester.ensureVisible(metric);
      await tester.tap(metric);
      await tester.pumpAndSettle();

      expect(find.text('/customers'), findsOneWidget);
    });

    testWidgets('los cinco accesos rápidos navegan a sus destinos', (
      tester,
    ) async {
      final router = _createRouter();

      await _pumpDashboard(tester, router: router);
      await tester.pumpAndSettle();

      const actions = <String, String>{
        'Registrar venta': '/sales/new',
        'Registrar compra': '/purchases/new',
        'Nuevo cliente': '/customers/new',
        'Nuevo producto': '/products/new',
        'Ver inventario': '/inventory',
      };

      for (final action in actions.entries) {
        final button = find.widgetWithText(OutlinedButton, action.key);

        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(
          find.text(action.value),
          findsOneWidget,
          reason: 'El acceso "${action.key}" debe navegar a ${action.value}.',
        );

        router.go('/');
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
      'un error de clientes no impide mostrar los demás indicadores',
      (tester) async {
        await _pumpDashboard(
          tester,
          customerStream: () =>
              Stream<List<Customer>>.error(StateError('Error de prueba')),
        );

        await tester.pumpAndSettle();

        expect(find.text('Clientes activos'), findsOneWidget);
        expect(find.byTooltip('Reintentar'), findsOneWidget);

        expect(find.text('Proveedores activos'), findsOneWidget);
        expect(find.text('Productos activos'), findsOneWidget);
        expect(find.text('Ventas confirmadas'), findsOneWidget);
        expect(find.text('Compras confirmadas'), findsOneWidget);
      },
    );

    testWidgets('permite reintentar la carga de clientes', (tester) async {
      var attempts = 0;

      await _pumpDashboard(
        tester,
        customerStream: () {
          attempts++;
          return Stream.error(StateError('Error de prueba'));
        },
      );

      await tester.pumpAndSettle();

      expect(attempts, 1);

      await tester.tap(find.byTooltip('Reintentar'));
      await tester.pumpAndSettle();

      expect(attempts, greaterThan(1));
    });

    testWidgets('adapta las columnas al ancho disponible', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpDashboard(tester);
      await tester.pumpAndSettle();

      var grid = tester.widget<GridView>(find.byType(GridView));
      var delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;

      expect(delegate.crossAxisCount, 1);

      tester.view.physicalSize = const Size(600, 900);
      await tester.pumpAndSettle();

      grid = tester.widget<GridView>(find.byType(GridView));
      delegate = grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;

      expect(delegate.crossAxisCount, 2);

      tester.view.physicalSize = const Size(900, 900);
      await tester.pumpAndSettle();

      grid = tester.widget<GridView>(find.byType(GridView));
      delegate = grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;

      expect(delegate.crossAxisCount, 3);

      tester.view.physicalSize = const Size(1300, 900);
      await tester.pumpAndSettle();

      grid = tester.widget<GridView>(find.byType(GridView));
      delegate = grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;

      expect(delegate.crossAxisCount, 4);
    });
  });
}

void _expectMetric(WidgetTester tester, String title, String expectedValue) {
  final card = find.ancestor(of: find.text(title), matching: find.byType(Card));

  expect(card, findsOneWidget);
  expect(
    find.descendant(of: card, matching: find.text(expectedValue)),
    findsOneWidget,
    reason: 'El indicador "$title" debe mostrar $expectedValue.',
  );
}

Future<void> _pumpDashboard(
  WidgetTester tester, {
  GoRouter? router,
  List<Customer> customers = const [],
  List<db.Supplier> suppliers = const [],
  List<db.Product> products = const [],
  List<InventoryStock> inventory = const [],
  List<db.Sale> sales = const [],
  List<domain_purchase.Purchase> purchases = const [],
  Stream<List<Customer>> Function()? customerStream,
}) async {
  final testRouter = router ?? _createRouter();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        domainCustomersStreamProvider(false).overrideWith(
          (ref) => customerStream?.call() ?? Stream.value(customers),
        ),
        suppliersStreamProvider(false)
            .overrideWith((ref) => Stream.value(suppliers)),
        productsStreamProvider(false)
            .overrideWith((ref) => Stream.value(products)),
        inventoryStreamProvider.overrideWith((ref) => Stream.value(inventory)),
        salesStreamProvider.overrideWith((ref) => Stream.value(sales)),
        domainPurchasesStreamProvider.overrideWith(
          (ref) => Stream.value(purchases),
        ),
      ],
      child: MaterialApp.router(routerConfig: testRouter),
    ),
  );
}

GoRouter _createRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const DashboardPage()),
      GoRoute(
        path: '/:destination',
        builder: (context, state) => Scaffold(body: Text(state.uri.path)),
      ),
      GoRoute(
        path: '/:destination/:action',
        builder: (context, state) => Scaffold(body: Text(state.uri.path)),
      ),
    ],
  );
}

Customer _customer(String id) {
  final now = DateTime(2026, 1, 1);

  return Customer(
    id: id,
    customerType: CustomerType.individual,
    name: 'Cliente $id',
    isActive: true,
    createdAt: now,
    updatedAt: now,
  );
}

db.Supplier _supplier(String id) {
  final now = DateTime(2026, 1, 1);

  return db.Supplier(
    id: id,
    name: 'Proveedor $id',
    isActive: true,
    createdAt: now,
    updatedAt: now,
  );
}

domain_product.Product _domainProduct(String id) {
  final now = DateTime(2026, 1, 1);

  return domain_product.Product(
    id: id,
    sku: id,
    name: 'Producto $id',
    description: null,
    category: null,
    unit: 'unit',
    trackInventory: true,
    isActive: true,
    createdAt: now,
    updatedAt: now,
  );
}

db.Product _product(String id) {
  final now = DateTime(2026, 1, 1);

  return db.Product(
    id: id,
    sku: id,
    name: 'Producto $id',
    unit: 'unit',
    trackInventory: true,
    isActive: true,
    createdAt: now,
    updatedAt: now,
  );
}

db.Sale _sale(String id, String status) {
  final now = DateTime(2026, 1, 1);

  return db.Sale(
    id: id,
    saleDate: now,
    currencyCode: 'CUP',
    exchangeRateToBaseSnapshot: '1',
    subtotalMinorUnits: 1000,
    discountMinorUnits: 0,
    taxMinorUnits: 0,
    totalMinorUnits: 1000,
    paymentType: 'cash',
    status: status,
    createdAt: now,
  );
}

domain_purchase.Purchase _purchase(String id, String status) {
  final now = DateTime(2026, 1, 1);

  return domain_purchase.Purchase(
    id: id,
    supplierId: 'SUP-$id',
    purchaseDate: now,
    currencyCode: 'CUP',
    exchangeRateToBaseSnapshot: '1',
    subtotalMinorUnits: 1000,
    discountMinorUnits: 0,
    taxMinorUnits: 0,
    totalMinorUnits: 1000,
    status: PurchaseStatus.values.byName(status),
    createdAt: now,
  );
}
