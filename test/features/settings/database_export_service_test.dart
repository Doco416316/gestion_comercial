import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/settings/data/currency_repository.dart';
import 'package:gestion_comercial/features/settings/data/database_export_service.dart';

void main() {
  late AppDatabase database;
  late CurrencyRepository currencyRepository;
  late DatabaseExportService exportService;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    currencyRepository = CurrencyRepository(database);
    exportService = DatabaseExportService(database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'Exporta todas las tablas y conserva los valores originales',
    () async {
      await currencyRepository.create(
        code: 'CUP',
        name: 'Peso cubano',
        symbol: 'CUP',
      );

      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'product-export-1',
              sku: 'EXP-001',
              name: 'Producto de exportaciÃ³n',
            ),
          );

      await database
          .into(database.productPrices)
          .insert(
            ProductPricesCompanion.insert(
              productId: 'product-export-1',
              currencyCode: 'CUP',
              amountMinorUnits: 12345,
            ),
          );

      final json = await exportService.createJsonExport();
      final decoded = jsonDecode(json) as Map<String, dynamic>;

      expect(decoded['formatVersion'], 1);
      expect(decoded['schemaVersion'], database.schemaVersion);

      final exportedAt = DateTime.tryParse(
        decoded['exportedAt'] as String,
      );

      expect(exportedAt, isNotNull);
      expect(exportedAt!.timeZoneOffset, Duration.zero);

      final tables = decoded['tables'] as Map<String, dynamic>;
      final expectedTableNames = database.allTables
          .map((table) => table.actualTableName)
          .toSet();

      expect(tables.keys.toSet(), expectedTableNames);
      expect(tables.length, database.allTables.length);

      final currencyRows =
          tables[database.currencies.actualTableName] as List<dynamic>;

      final exportedCurrency = currencyRows
          .cast<Map<String, dynamic>>()
          .singleWhere((row) => row['code'] == 'CUP');

      expect(exportedCurrency['name'], 'Peso cubano');
      expect(exportedCurrency['symbol'], 'CUP');

      final priceRows =
          tables[database.productPrices.actualTableName] as List<dynamic>;

      final exportedPrice = priceRows
          .cast<Map<String, dynamic>>()
          .singleWhere(
            (row) => row['product_id'] == 'product-export-1',
          );

      expect(exportedPrice['amount_minor_units'], 12345);
    },
  );
}
