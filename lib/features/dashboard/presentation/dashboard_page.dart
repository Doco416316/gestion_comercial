import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gestion_comercial/features/customers/presentation/providers/customer_providers.dart';
import 'package:gestion_comercial/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:gestion_comercial/features/products/presentation/providers/product_providers.dart';
import 'package:gestion_comercial/features/purchases/domain/enums/purchase_status.dart';
import 'package:gestion_comercial/features/purchases/presentation/providers/purchase_providers.dart';
import 'package:gestion_comercial/features/sales/presentation/providers/sales_providers.dart';
import 'package:gestion_comercial/features/suppliers/presentation/providers/supplier_providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customers = ref.watch(domainCustomersStreamProvider(false));
    final suppliers = ref.watch(suppliersStreamProvider(false));
    final products = ref.watch(productsStreamProvider(false));
    final inventory = ref.watch(inventoryStreamProvider);
    final sales = ref.watch(salesStreamProvider);
    final purchases = ref.watch(domainPurchasesStreamProvider);

    final metrics = <_DashboardMetricData>[
      _DashboardMetricData(
        title: 'Clientes activos',
        icon: Icons.people_outline,
        value: customers.whenData((items) => items.length),
        route: '/customers',
        onRetry: () => ref.invalidate(domainCustomersStreamProvider(false)),
      ),
      _DashboardMetricData(
        title: 'Proveedores activos',
        icon: Icons.local_shipping_outlined,
        value: suppliers.whenData((items) => items.length),
        route: '/suppliers',
        onRetry: () => ref.invalidate(suppliersStreamProvider(false)),
      ),
      _DashboardMetricData(
        title: 'Productos activos',
        icon: Icons.inventory_2_outlined,
        value: products.whenData((items) => items.length),
        route: '/products',
        onRetry: () => ref.invalidate(productsStreamProvider(false)),
      ),
      _DashboardMetricData(
        title: 'Productos sin existencias',
        icon: Icons.warning_amber_outlined,
        value: inventory.whenData(
          (items) => items.where((item) => item.quantityMilliUnits <= 0).length,
        ),
        route: '/inventory',
        onRetry: () => ref.invalidate(inventoryStreamProvider),
      ),
      _DashboardMetricData(
        title: 'Ventas confirmadas',
        icon: Icons.point_of_sale_outlined,
        value: sales.whenData(
          (items) => items.where((item) => item.status == 'confirmed').length,
        ),
        route: '/sales',
        onRetry: () => ref.invalidate(salesStreamProvider),
      ),
      _DashboardMetricData(
        title: 'Ventas en borrador',
        icon: Icons.edit_note_outlined,
        value: sales.whenData(
          (items) => items.where((item) => item.status == 'draft').length,
        ),
        route: '/sales',
        onRetry: () => ref.invalidate(salesStreamProvider),
      ),
      _DashboardMetricData(
        title: 'Compras confirmadas',
        icon: Icons.shopping_bag_outlined,
        value: purchases.whenData(
          (items) => items
              .where((item) => item.status == PurchaseStatus.confirmed)
              .length,
        ),
        route: '/purchases',
        onRetry: () => ref.invalidate(domainPurchasesStreamProvider),
      ),
      _DashboardMetricData(
        title: 'Compras en borrador',
        icon: Icons.pending_actions_outlined,
        value: purchases.whenData(
          (items) =>
              items.where((item) => item.status == PurchaseStatus.draft).length,
        ),
        route: '/purchases',
        onRetry: () => ref.invalidate(domainPurchasesStreamProvider),
      ),
      _DashboardMetricData(
        title: 'Ventas canceladas',
        icon: Icons.cancel_outlined,
        value: sales.whenData(
          (items) => items.where((item) => item.status == 'cancelled').length,
        ),
        route: '/sales',
        onRetry: () => ref.invalidate(salesStreamProvider),
      ),
      _DashboardMetricData(
        title: 'Compras canceladas',
        icon: Icons.remove_shopping_cart_outlined,
        value: purchases.whenData(
          (items) => items
              .where((item) => item.status == PurchaseStatus.cancelled)
              .length,
        ),
        route: '/purchases',
        onRetry: () => ref.invalidate(domainPurchasesStreamProvider),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 1200
                ? 4
                : width >= 800
                ? 3
                : width >= 520
                ? 2
                : 1;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Panel principal',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Resumen general de la actividad comercial.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Resumen',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: metrics.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 132,
                    ),
                    itemBuilder: (context, index) {
                      final metric = metrics[index];

                      return _MetricCard(
                        metric: metric,
                        onTap: () => context.go(metric.route),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Accesos rápidos',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _QuickAction(
                        label: 'Registrar venta',
                        icon: Icons.add_shopping_cart,
                        onTap: () => context.go('/sales/new'),
                      ),
                      _QuickAction(
                        label: 'Registrar compra',
                        icon: Icons.add_business_outlined,
                        onTap: () => context.go('/purchases/new'),
                      ),
                      _QuickAction(
                        label: 'Nuevo cliente',
                        icon: Icons.person_add_alt_1_outlined,
                        onTap: () => context.go('/customers/new'),
                      ),
                      _QuickAction(
                        label: 'Nuevo producto',
                        icon: Icons.add_box_outlined,
                        onTap: () => context.go('/products/new'),
                      ),
                      _QuickAction(
                        label: 'Ver inventario',
                        icon: Icons.warehouse_outlined,
                        onTap: () => context.go('/inventory'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DashboardMetricData {
  const _DashboardMetricData({
    required this.title,
    required this.icon,
    required this.value,
    required this.route,
    required this.onRetry,
  });

  final String title;
  final IconData icon;
  final AsyncValue<int> value;
  final String route;
  final VoidCallback onRetry;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric, required this.onTap});

  final _DashboardMetricData metric;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(metric.icon, color: theme.colorScheme.primary, size: 22),
                  const Spacer(),
                  const Icon(Icons.arrow_forward_ios, size: 14),
                ],
              ),
              metric.value.when(
                data: (value) => Text(
                  value.toString(),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                loading: () => const SizedBox(
                  height: 30,
                  width: 30,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                error: (_, _) => Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Reintentar',
                      visualDensity: VisualDensity.compact,
                      onPressed: metric.onRetry,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
              Text(
                metric.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
