import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart' as db;
import '../../../../core/providers/database_provider.dart';
import '../../../customers/presentation/providers/customer_providers.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../../products/presentation/providers/product_providers.dart';
import '../../data/drift_sale_currency_repository.dart';
import '../../data/drift_sale_line_catalog_repository.dart';
import '../../data/drift_sales_repository.dart';
import '../../data/sales_repository.dart' as legacy;
import '../../domain/entities/currency.dart' as domain;
import '../../domain/entities/sale.dart' as domain;
import '../../domain/entities/sale_detail.dart' as domain;
import '../../domain/entities/sale_payment.dart' as domain;
import '../../domain/entities/sale_refund.dart' as domain;
import '../../domain/enums/sale_status.dart';
import '../../domain/repositories/sale_currency_repository.dart';
import '../../domain/repositories/sale_line_catalog_repository.dart';
import '../../domain/repositories/sales_repository.dart' as contract;

// -----------------------------------------------------------------------------
// Repositorio legado: conserva la implementación transaccional existente.
// -----------------------------------------------------------------------------

final legacySalesRepositoryProvider = Provider<legacy.SalesRepository>((ref) {
  return legacy.SalesRepository(
    ref.watch(appDatabaseProvider),
    inventoryMovementCorrection: ref.watch(inventoryRepositoryProvider),
  );
});

// -----------------------------------------------------------------------------
// Repositorio de dominio.
// -----------------------------------------------------------------------------

final salesRepositoryProvider = Provider<contract.SalesRepository>((ref) {
  return DriftSalesRepository(ref.watch(legacySalesRepositoryProvider));
});

// -----------------------------------------------------------------------------
// Streams de ventas.
// El provider legado se conserva para Dashboard y pruebas existentes.
// -----------------------------------------------------------------------------

final salesStreamProvider = StreamProvider<List<db.Sale>>((ref) {
  return ref.watch(legacySalesRepositoryProvider).watchAll();
});

final domainSalesStreamProvider = StreamProvider<List<domain.Sale>>((ref) {
  return ref.watch(salesRepositoryProvider).watchAll();
});

final salesByStatusStreamProvider =
    StreamProvider.family<List<domain.Sale>, SaleStatus>((ref, status) {
      return ref.watch(salesRepositoryProvider).watchByStatus(status);
    });

final saleByIdProvider = StreamProvider.family<domain.Sale?, String>((ref, id) {
  return ref.watch(salesRepositoryProvider).watchAll().map((sales) {
    for (final sale in sales) {
      if (sale.id == id) return sale;
    }
    return null;
  });
});

final saleDetailsProvider =
    StreamProvider.family<List<domain.SaleDetail>, String>((ref, id) {
      return ref.watch(salesRepositoryProvider).watchDetails(id);
    });

final salePaymentsProvider =
    StreamProvider.family<List<domain.SalePayment>, String>((ref, id) {
      return ref.watch(salesRepositoryProvider).watchPayments(id);
    });

final saleRefundsProvider =
    StreamProvider.family<List<domain.SaleRefund>, String>((ref, id) {
      return ref.watch(salesRepositoryProvider).watchRefunds(id);
    });

// -----------------------------------------------------------------------------
// Clientes y productos mediante entidades de dominio.
// -----------------------------------------------------------------------------

final salesCustomersProvider = domainCustomersStreamProvider(false);

final salesProductsProvider = domainProductsStreamProvider(false);

// -----------------------------------------------------------------------------
// Monedas.
// -----------------------------------------------------------------------------

final saleCurrencyRepositoryProvider = Provider<SaleCurrencyRepository>((ref) {
  return DriftSaleCurrencyRepository(ref.watch(appDatabaseProvider));
});

final salesCurrenciesProvider = StreamProvider<List<domain.Currency>>((ref) {
  return ref.watch(saleCurrencyRepositoryProvider).watchActiveCurrencies();
});

// -----------------------------------------------------------------------------
// Catálogo de líneas de venta.
// -----------------------------------------------------------------------------

final saleLineCatalogRepositoryProvider = Provider<SaleLineCatalogRepository>((
  ref,
) {
  return DriftSaleLineCatalogRepository(ref.watch(appDatabaseProvider));
});
