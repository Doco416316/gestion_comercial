
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/app/app.dart';
import 'package:gestion_comercial/features/customers/presentation/providers/customer_providers.dart';
import 'package:gestion_comercial/features/suppliers/presentation/providers/supplier_providers.dart';
import 'package:gestion_comercial/features/products/presentation/providers/product_providers.dart';
import 'package:gestion_comercial/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:gestion_comercial/features/sales/presentation/providers/sales_providers.dart';
import 'package:gestion_comercial/features/purchases/presentation/providers/purchase_providers.dart';

void main() {
  testWidgets('La aplicación muestra el panel principal', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          domainCustomersStreamProvider(false).overrideWith(
  (ref) => Stream.value([]),
),
          suppliersStreamProvider(false).overrideWith(
            (ref) => Stream.value([]),
          ),
          productsStreamProvider(false).overrideWith(
            (ref) => Stream.value([]),
          ),
          inventoryStreamProvider.overrideWith(
            (ref) => Stream.value([]),
          ),
          salesStreamProvider.overrideWith(
            (ref) => Stream.value([]),
          ),
          purchasesStreamProvider.overrideWith(
            (ref) => Stream.value([]),
          ),
        ],
        child: const GestionComercialApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('Panel principal'), findsOneWidget);
    expect(
      find.text('Resumen general de la actividad comercial.'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
