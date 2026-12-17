import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/settings/data/currency_repository.dart';
import 'package:gestion_comercial/features/settings/data/database_backup_service.dart';

void main() {
  late AppDatabase database;
  late CurrencyRepository currencyRepository;
  late Directory temporaryDirectory;
  late DatabaseBackupService backupService;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    currencyRepository = CurrencyRepository(database);
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'gestion_comercial_backup_test_',
    );
    backupService = DatabaseBackupService(
      database,
      temporaryDirectoryProvider: () async => temporaryDirectory,
    );
  });

  tearDown(() async {
    await database.close();
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test(
    'Crea una copia SQLite íntegra que conserva datos, índices y triggers',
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
              id: 'product-backup-1',
              sku: 'BKP-001',
              name: 'Producto de respaldo',
            ),
          );

      await database
          .into(database.productPrices)
          .insert(
            ProductPricesCompanion.insert(
              productId: 'product-backup-1',
              currencyCode: 'CUP',
              amountMinorUnits: 98765,
            ),
          );

      final backupFile = await backupService.createBackupFile();

      expect(await backupFile.exists(), isTrue);
      expect(await backupFile.length(), greaterThan(0));

      final backupDatabase = sqlite3.sqlite3.open(
        backupFile.path,
        mode: sqlite3.OpenMode.readOnly,
      );

      try {
        expect(
          backupDatabase.select('PRAGMA integrity_check').single.values.first,
          'ok',
        );
        expect(backupDatabase.select('PRAGMA foreign_key_check'), isEmpty);
        expect(
          backupDatabase.select('PRAGMA user_version').single['user_version'],
          database.schemaVersion,
        );

        final currency = backupDatabase.select(
          'SELECT code, name, symbol FROM currencies WHERE code = ?',
          ['CUP'],
        ).single;
        expect(currency['name'], 'Peso cubano');
        expect(currency['symbol'], 'CUP');

        final price = backupDatabase.select(
          'SELECT amount_minor_units FROM product_prices '
          'WHERE product_id = ? AND currency_code = ?',
          ['product-backup-1', 'CUP'],
        ).single;
        expect(price['amount_minor_units'], 98765);

        final trigger = backupDatabase.select(
          "SELECT name FROM sqlite_master "
          "WHERE type = 'trigger' "
          "AND name = 'prevent_confirmed_sale_update'",
        );
        expect(trigger, hasLength(1));

        final index = backupDatabase.select(
          "SELECT name FROM sqlite_master "
          "WHERE type = 'index' "
          "AND name = 'unique_base_currency'",
        );
        expect(index, hasLength(1));
      } finally {
        backupDatabase.close();
      }
    },
  );
}
