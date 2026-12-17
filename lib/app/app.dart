import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../features/customers/domain/entities/customer.dart' as customer_domain;
import '../features/customers/presentation/customer_form_page.dart';
import '../features/customers/presentation/customer_list_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/inventory/presentation/inventory_page.dart';
import '../features/products/domain/entities/product.dart' as product_domain;
import '../features/products/presentation/product_form_page.dart';
import '../features/products/presentation/product_list_page.dart';
import '../features/suppliers/domain/entities/supplier.dart' as supplier_domain;
import '../features/suppliers/presentation/supplier_form_page.dart';
import '../features/suppliers/presentation/supplier_list_page.dart';
import '../features/sales/presentation/sales_page.dart';
import '../features/sales/presentation/sale_form_page.dart';
import '../features/sales/presentation/sale_detail_page.dart';
import '../features/purchases/presentation/purchases_page.dart';
import '../features/purchases/presentation/purchase_form_page.dart';
import '../features/purchases/presentation/purchase_detail_page.dart';
import '../features/purchases/presentation/purchase_receipt_page.dart';
import '../features/purchases/presentation/purchase_payment_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/reports/presentation/reports_page.dart';
import 'navigation/app_shell.dart';
import 'navigation/placeholder_page.dart';
import 'theme/app_theme.dart';

final GoRouter _router = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        return AppShell(child: child);
      },
      routes: [
        GoRoute(path: '/', builder: (context, state) => const DashboardPage()),
        GoRoute(
          path: '/customers',
          builder: (context, state) => const CustomerListPage(),
        ),
        GoRoute(
          path: '/customers/new',
          builder: (context, state) => const CustomerFormPage(),
        ),
        GoRoute(
          path: '/customers/edit',
          builder: (context, state) {
            final customer = state.extra;

            if (customer is! customer_domain.Customer) {
              return const PlaceholderPage(
                title: 'Cliente no disponible',
                description: 'No se recibieron los datos del cliente.',
                icon: Icons.error_outline,
              );
            }

            return CustomerFormPage(customer: customer);
          },
        ),
        GoRoute(
          path: '/suppliers',
          builder: (context, state) => const SupplierListPage(),
        ),
        GoRoute(
          path: '/suppliers/new',
          builder: (context, state) => const SupplierFormPage(),
        ),
        GoRoute(
          path: '/suppliers/edit',
          builder: (context, state) {
            final supplier = state.extra;

            if (supplier is! supplier_domain.Supplier) {
              return const PlaceholderPage(
                title: 'Proveedor no disponible',
                description: 'No se recibieron los datos del proveedor.',
                icon: Icons.error_outline,
              );
            }

            return SupplierFormPage(supplier: supplier);
          },
        ),
        GoRoute(
          path: '/products',
          builder: (context, state) => const ProductListPage(),
        ),
        GoRoute(
          path: '/products/new',
          builder: (context, state) => const ProductFormPage(),
        ),
        GoRoute(
          path: '/products/edit',
          builder: (context, state) {
            final product = state.extra;

            if (product is! product_domain.Product) {
              return const PlaceholderPage(
                title: 'Producto no disponible',
                description: 'No se recibieron los datos del producto.',
                icon: Icons.error_outline,
              );
            }

            return ProductFormPage(product: product);
          },
        ),
        GoRoute(
          path: '/inventory',
          builder: (context, state) => const InventoryPage(),
        ),
        GoRoute(path: '/sales', builder: (context, state) => const SalesPage()),
        GoRoute(
          path: '/sales/new',
          builder: (context, state) => const SaleFormPage(),
        ),
        GoRoute(
          path: '/sales/detail',
          builder: (context, state) {
            final saleId = state.extra;

            if (saleId is! String || saleId.isEmpty) {
              return const PlaceholderPage(
                title: 'Venta no disponible',
                description: 'No se recibió el identificador de la venta.',
                icon: Icons.error_outline,
              );
            }

            return SaleDetailPage(saleId: saleId);
          },
        ),
        GoRoute(
          path: '/purchases',
          builder: (context, state) => const PurchasesPage(),
        ),
        GoRoute(
          path: '/purchases/new',
          builder: (context, state) => const PurchaseFormPage(),
        ),
        GoRoute(
          path: '/purchases/detail',
          builder: (context, state) {
            final purchaseId = state.extra;

            if (purchaseId is! String || purchaseId.isEmpty) {
              return const PlaceholderPage(
                title: 'Compra no disponible',
                description: 'No se pudo identificar la compra solicitada.',
                icon: Icons.shopping_cart_outlined,
              );
            }

            return PurchaseDetailPage(purchaseId: purchaseId);
          },
        ),
        GoRoute(
          path: '/purchases/receipt',
          builder: (context, state) {
            final purchaseId = state.extra;

            if (purchaseId is! String || purchaseId.isEmpty) {
              return const PlaceholderPage(
                title: 'Recepción no disponible',
                description: 'No se pudo identificar la compra solicitada.',
                icon: Icons.inventory_2_outlined,
              );
            }

            return PurchaseReceiptPage(purchaseId: purchaseId);
          },
        ),
        GoRoute(
          path: '/purchases/payment',
          builder: (context, state) {
            final purchaseId = state.extra;

            if (purchaseId is! String || purchaseId.isEmpty) {
              return const PlaceholderPage(
                title: 'Pago no disponible',
                description: 'No se pudo identificar la compra solicitada.',
                icon: Icons.payments_outlined,
              );
            }

            return PurchasePaymentPage(purchaseId: purchaseId);
          },
        ),
        GoRoute(
          path: '/reports',
          builder: (context, state) => const ReportsPage(),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsPage(),
        ),
      ],
    ),
  ],
);

class GestionComercialApp extends StatelessWidget {
  const GestionComercialApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Gestión Comercial',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}
