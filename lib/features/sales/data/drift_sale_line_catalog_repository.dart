import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' as db;
import '../../products/data/mappers/product_mapper.dart';
import '../domain/entities/sale_line_catalog.dart';
import '../domain/repositories/sale_line_catalog_repository.dart';
import 'mappers/currency_mapper.dart';

/// Consulta mediante Drift los datos necesarios para agregar líneas de venta.
final class DriftSaleLineCatalogRepository
    implements SaleLineCatalogRepository {
  DriftSaleLineCatalogRepository(this._database);

  final db.AppDatabase _database;

  @override
  Future<SaleLineCatalog> getCatalog(String currencyCode) async {
    final normalizedCurrencyCode = currencyCode.trim().toUpperCase();

    final productRows =
        await (_database.select(_database.products)
              ..where((table) => table.isActive.equals(true))
              ..orderBy([(table) => OrderingTerm.asc(table.name)]))
            .get();

    final priceRows =
        await (_database.select(_database.productPrices)..where(
              (table) => table.currencyCode.equals(normalizedCurrencyCode),
            ))
            .get();

    final stockRows = await _database.select(_database.inventoryBalances).get();

    final currencyRow =
        await (_database.select(_database.currencies)
              ..where((table) => table.code.equals(normalizedCurrencyCode)))
            .getSingleOrNull();

    if (currencyRow == null) {
      throw StateError('La moneda de la venta no existe.');
    }

    return SaleLineCatalog(
      products: productRows
          .map(ProductMapper.fromDrift)
          .toList(growable: false),
      prices: {
        for (final row in priceRows) row.productId: row.amountMinorUnits,
      },
      stock: {
        for (final row in stockRows) row.productId: row.quantityMilliUnits,
      },
      currencyDigits: CurrencyMapper.fromDrift(currencyRow).decimalDigits,
    );
  }
}
