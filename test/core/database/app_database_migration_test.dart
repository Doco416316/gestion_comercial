import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

Future<(Directory, File)> createVersion20InventoryFixture({
  required bool inconsistentBalance,
}) async {
  final temporaryDirectory = await Directory.systemTemp.createTemp(
    'inventory_integrity_migration_test_',
  );

  final databaseFile = File(
    '${temporaryDirectory.path}${Platform.pathSeparator}migration.sqlite',
  );

  final database = AppDatabase.forTesting(NativeDatabase(databaseFile));

  try {
    await database.select(database.products).get();

    await database.customStatement('''
      INSERT INTO products (
        id,
        sku,
        name,
        track_inventory
      )
      VALUES (
        'inventory-product',
        'SKU-INVENTORY',
        'Producto de prueba',
        1
      )
    ''');

    await database.customStatement('''
      INSERT INTO inventory_movements (
        id,
        product_id,
        movement_type,
        quantity_milli_units,
        reason
      )
      VALUES (
        'inventory-entry',
        'inventory-product',
        'entry',
        1000,
        'Entrada inicial'
      )
    ''');

    await database.customStatement('''
      DROP TRIGGER IF EXISTS validate_inventory_balance_insert
    ''');

    await database.customStatement('''
      DROP TRIGGER IF EXISTS validate_inventory_balance_update
    ''');

    await database.customStatement('''
      DROP TRIGGER IF EXISTS prevent_inventory_balance_delete
    ''');

    if (inconsistentBalance) {
      await database.customStatement('''
        UPDATE inventory_balances
        SET quantity_milli_units = 999
        WHERE product_id = 'inventory-product'
      ''');
    }

    await database.customStatement('PRAGMA user_version = 20');
  } finally {
    await database.close();
  }

  return (temporaryDirectory, databaseFile);
}

void main() {
  Future<void> verifyMigrationFrom(int oldVersion) async {
    final executor = NativeDatabase.memory(
      setup: (db) {
        db.execute('''
          CREATE TABLE products (
            id TEXT NOT NULL PRIMARY KEY,
            sku TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            description TEXT,
            category TEXT,
            unit TEXT NOT NULL DEFAULT 'unidad',
            track_inventory INTEGER NOT NULL DEFAULT 1,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE inventory_movements (
            id TEXT NOT NULL PRIMARY KEY,
            product_id TEXT NOT NULL,
            movement_type TEXT NOT NULL,
            quantity_milli_units INTEGER NOT NULL,
            reason TEXT NOT NULL,
            reference TEXT,
            correction_of_id TEXT,
            created_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          INSERT INTO products (id, sku, name)
          VALUES ('product-1', 'SKU-1', 'Producto de prueba')
        ''');

        db.execute('''
          INSERT INTO inventory_movements (
            id,
            product_id,
            movement_type,
            quantity_milli_units,
            reason
          )
          VALUES (
            'original',
            'product-1',
            'entry',
            1000,
            'Entrada inicial'
          )
        ''');

        db.execute('PRAGMA user_version = $oldVersion');
      },
    );

    final database = AppDatabase.forTesting(executor);

    try {
      final existing = await database
          .customSelect('SELECT id FROM inventory_movements')
          .get();

      expect(existing.length, 1);
      expect(existing.first.read<String>('id'), 'original');

      // El saldo histórico debe reconstruirse.
      final initialStock = await database
          .customSelect(
            "SELECT quantity_milli_units "
            "FROM inventory_balances "
            "WHERE product_id = 'product-1'",
          )
          .getSingle();

      expect(initialStock.read<int>('quantity_milli_units'), 1000);

      // La primera corrección debe permitirse.
      await database.customStatement('''
        INSERT INTO inventory_movements (
          id,
          product_id,
          movement_type,
          quantity_milli_units,
          reason,
          correction_of_id
        )
        VALUES (
          'compensation',
          'product-1',
          'exit',
          1000,
          'Corrección de entrada',
          'original'
        )
      ''');

      final correctedStock = await database
          .customSelect(
            "SELECT quantity_milli_units "
            "FROM inventory_balances "
            "WHERE product_id = 'product-1'",
          )
          .getSingle();

      expect(correctedStock.read<int>('quantity_milli_units'), 0);

      // No debe permitirse corregir una compensación.
      await expectLater(
        database.customStatement('''
          INSERT INTO inventory_movements (
            id,
            product_id,
            movement_type,
            quantity_milli_units,
            reason,
            correction_of_id
          )
          VALUES (
            'chained',
            'product-1',
            'entry',
            1000,
            'Corrección encadenada',
            'compensation'
          )
        '''),
        throwsA(anything),
      );

      // Tampoco se debe permitir un saldo negativo.
      await expectLater(
        database.customStatement('''
          INSERT INTO inventory_movements (
            id,
            product_id,
            movement_type,
            quantity_milli_units,
            reason
          )
          VALUES (
            'invalid-exit',
            'product-1',
            'exit',
            1,
            'Salida inválida'
          )
        '''),
        throwsA(anything),
      );

      // No se debe permitir un tipo desconocido.
      await expectLater(
        database.customStatement('''
          INSERT INTO inventory_movements (
            id,
            product_id,
            movement_type,
            quantity_milli_units,
            reason
          )
          VALUES (
            'invalid-type',
            'product-1',
            'unknown',
            1,
            'Tipo inválido'
          )
        '''),
        throwsA(anything),
      );

      final finalMovements = await database
          .customSelect('SELECT id FROM inventory_movements')
          .get();

      expect(finalMovements.length, 2);
    } finally {
      await database.close();
    }
  }

  test('migra de version 3 a 6', () async {
    await verifyMigrationFrom(3);
  });

  test('migra de version 4 a 6', () async {
    await verifyMigrationFrom(4);
  });

  test('migra de version 5 a 6', () async {
    await verifyMigrationFrom(5);
  });

  Future<void> verifyMigrationFrom7To21() async {
    const timestamp = 1735689600000;

    final executor = NativeDatabase.memory(
      setup: (db) {
        db.execute('PRAGMA foreign_keys = ON');

        // Esquema anterior: versión 7.
        db.execute('''
          CREATE TABLE currencies (
            code TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            symbol TEXT NOT NULL,
            decimal_digits INTEGER NOT NULL DEFAULT 2,
            is_active INTEGER NOT NULL DEFAULT 1,
            is_base INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE products (
            id TEXT NOT NULL PRIMARY KEY,
            sku TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            description TEXT,
            category TEXT,
            unit TEXT NOT NULL DEFAULT 'unidad',
            track_inventory INTEGER NOT NULL DEFAULT 1,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE product_prices (
            product_id TEXT NOT NULL,
            currency_code TEXT NOT NULL,
            amount_minor_units INTEGER NOT NULL,
            updated_at INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (product_id, currency_code),
            FOREIGN KEY (product_id)
              REFERENCES products(id) ON DELETE CASCADE,
            FOREIGN KEY (currency_code)
              REFERENCES currencies(code)
          )
        ''');

        db.execute('''
          CREATE TABLE inventory_movements (
            id TEXT NOT NULL PRIMARY KEY,
            product_id TEXT NOT NULL,
            movement_type TEXT NOT NULL,
            quantity_milli_units INTEGER NOT NULL,
            reason TEXT NOT NULL,
            reference TEXT,
            correction_of_id TEXT,
            created_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (product_id)
              REFERENCES products(id) ON DELETE RESTRICT,
            FOREIGN KEY (correction_of_id)
              REFERENCES inventory_movements(id) ON DELETE RESTRICT
          )
        ''');

        db.execute('''
          CREATE TABLE inventory_balances (
            product_id TEXT NOT NULL PRIMARY KEY,
            quantity_milli_units INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (product_id)
              REFERENCES products(id) ON DELETE RESTRICT
          )
        ''');

        // Índices que ya existían en la versión 7.
        db.execute('''
          CREATE UNIQUE INDEX unique_base_currency
          ON currencies (is_base)
          WHERE is_base = 1
        ''');

        db.execute('''
          CREATE UNIQUE INDEX unique_inventory_movement_correction
          ON inventory_movements (correction_of_id)
          WHERE correction_of_id IS NOT NULL
        ''');

        // Datos históricos.
        db.execute('''
          INSERT INTO currencies (
            code,
            name,
            symbol,
            decimal_digits,
            is_active,
            is_base,
            created_at
          )
          VALUES (
            'CUP',
            'Peso cubano',
            'CUP',
            2,
            1,
            1,
            $timestamp
          )
        ''');

        db.execute('''
          INSERT INTO products (
            id,
            sku,
            name,
            description,
            category,
            unit,
            track_inventory,
            is_active,
            created_at,
            updated_at
          )
          VALUES (
            'product-1',
            'SKU-001',
            'Producto de prueba',
            'Descripción histórica',
            'General',
            'unidad',
            1,
            1,
            $timestamp,
            $timestamp
          )
        ''');

        db.execute('''
          INSERT INTO product_prices (
            product_id,
            currency_code,
            amount_minor_units,
            updated_at
          )
          VALUES (
            'product-1',
            'CUP',
            15000,
            $timestamp
          )
        ''');

        db.execute('''
          INSERT INTO inventory_movements (
            id,
            product_id,
            movement_type,
            quantity_milli_units,
            reason,
            reference,
            correction_of_id,
            created_at
          )
          VALUES (
            'movement-1',
            'product-1',
            'entry',
            12500,
            'Inventario inicial',
            'REF-001',
            NULL,
            $timestamp
          )
        ''');

        db.execute('''
          INSERT INTO inventory_balances (
            product_id,
            quantity_milli_units,
            updated_at
          )
          VALUES (
            'product-1',
            12500,
            $timestamp
          )
        ''');

        // Simula una base de datos que ya estaba en versión 7.
        db.execute('PRAGMA user_version = 7');
      },
    );

    final database = AppDatabase.forTesting(executor);

    try {
      // La primera consulta fuerza la apertura y migración.
      final currencies = await database.select(database.currencies).get();

      expect(currencies, hasLength(1));
      expect(currencies.single.code, 'CUP');
      expect(currencies.single.isBase, isTrue);

      // Comprueba que los productos se conservaron.
      final products = await database.select(database.products).get();

      expect(products, hasLength(1));
      expect(products.single.id, 'product-1');
      expect(products.single.sku, 'SKU-001');
      expect(products.single.name, 'Producto de prueba');

      // Comprueba los precios históricos.
      final prices = await database.select(database.productPrices).get();

      expect(prices, hasLength(1));
      expect(prices.single.amountMinorUnits, 15000);

      // Comprueba los movimientos históricos.
      final movements = await database
          .select(database.inventoryMovements)
          .get();

      expect(movements, hasLength(1));
      expect(movements.single.id, 'movement-1');
      expect(movements.single.quantityMilliUnits, 12500);

      // La migración no debe reconstruir ni alterar los saldos.
      final balances = await database.select(database.inventoryBalances).get();

      expect(balances, hasLength(1));
      expect(balances.single.productId, 'product-1');
      expect(balances.single.quantityMilliUnits, 12500);

      // Comprueba que las siete tablas nuevas fueron creadas.
      final tableRows = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'table'
      ''').get();

      final tableNames = tableRows
          .map((row) => row.read<String>('name'))
          .toSet();

      const newTables = {
        'suppliers',
        'exchange_rates',
        'purchases',
        'purchase_details',
        'purchase_receipts',
        'purchase_receipt_details',
        'supplier_payments',
        'customers',
        'sales',
        'sale_details',
        'sale_payments',
        'sale_refunds',
      };

      expect(tableNames, containsAll(newTables));

      // Comprueba los índices nuevos.
      final indexRows = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'index'
      ''').get();

      final indexNames = indexRows
          .map((row) => row.read<String>('name'))
          .toSet();

      const expectedIndexes = {
        'unique_exchange_rate_currency_effective_at',
        'unique_supplier_purchase_document',
        'unique_purchase_receipt_inventory_movement',
        'idx_purchases_supplier',
        'idx_purchase_details_purchase',
        'idx_purchase_details_product',
        'idx_purchase_receipts_purchase',
        'idx_receipt_details_purchase_detail',
        'idx_supplier_payments_purchase',
        'unique_customer_document',
        'unique_sale_document_number',
        'unique_sale_detail_inventory_movement',
        'idx_sales_customer_date',
        'idx_sales_date',
        'idx_sale_details_sale',
        'idx_sale_details_product',
        'idx_sale_payments_sale_date',
        'idx_sale_refunds_sale_date',
      };

      expect(indexNames, containsAll(expectedIndexes));

      // Los índices anteriores también deben permanecer.
      expect(indexNames, contains('unique_base_currency'));
      expect(indexNames, contains('unique_inventory_movement_correction'));

      // Verifica que la versión quedó actualizada.
      final versionRow = await database
          .customSelect('PRAGMA user_version')
          .getSingle();

      expect(versionRow.read<int>('user_version'), 23);

      // Comprueba la integridad de las relaciones.
      final foreignKeyViolations = await database
          .customSelect('PRAGMA foreign_key_check')
          .get();

      expect(foreignKeyViolations, isEmpty);
    } finally {
      await database.close();
    }
  }

  Future<void> verifyMigrationFrom9To21() async {
    const timestamp = 1735689600000;

    final executor = NativeDatabase.memory(
      setup: (db) {
        db.execute('PRAGMA foreign_keys = ON');

        // Esquema mínimo de la versión 9 necesario para esta migración.
        db.execute('''
          CREATE TABLE currencies (
            code TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            symbol TEXT NOT NULL,
            decimal_digits INTEGER NOT NULL DEFAULT 2,
            is_active INTEGER NOT NULL DEFAULT 1,
            is_base INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE suppliers (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            tax_id TEXT,
            phone TEXT,
            email TEXT,
            address TEXT,
            notes TEXT,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE exchange_rates (
            id TEXT NOT NULL PRIMARY KEY,
            currency_code TEXT NOT NULL,
            rate_to_base TEXT NOT NULL,
            effective_at INTEGER NOT NULL,
            created_by_user_id TEXT,
            created_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (currency_code)
              REFERENCES currencies(code)
          )
        ''');

        db.execute('''
          CREATE TABLE products (
            id TEXT NOT NULL PRIMARY KEY,
            sku TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            description TEXT,
            category TEXT,
            unit TEXT NOT NULL DEFAULT 'unidad',
            track_inventory INTEGER NOT NULL DEFAULT 1,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
  CREATE TABLE inventory_balances (
    product_id TEXT NOT NULL PRIMARY KEY,
    quantity_milli_units INTEGER NOT NULL DEFAULT 0,
    updated_at INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (product_id)
      REFERENCES products(id) ON DELETE RESTRICT
  )
''');

        db.execute('''
  INSERT INTO products (id, sku, name)
  VALUES ('product-1', 'SKU-001', 'Producto histórico')
''');

        db.execute('''
  INSERT INTO inventory_balances (
    product_id,
    quantity_milli_units,
    updated_at
  )
  VALUES ('product-1', 0, 0)
''');

        db.execute('''
          CREATE TABLE purchases (
            id TEXT NOT NULL PRIMARY KEY,
            supplier_id TEXT NOT NULL,
            document_number TEXT,
            purchase_date INTEGER NOT NULL,
            currency_code TEXT NOT NULL,
            exchange_rate_to_base_snapshot TEXT NOT NULL,
            subtotal_minor_units INTEGER NOT NULL,
            discount_minor_units INTEGER NOT NULL DEFAULT 0,
            tax_minor_units INTEGER NOT NULL DEFAULT 0,
            total_minor_units INTEGER NOT NULL,
            notes TEXT,
            created_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (supplier_id)
              REFERENCES suppliers(id) ON DELETE RESTRICT,
            FOREIGN KEY (currency_code)
              REFERENCES currencies(code)
          )
        ''');

        db.execute('''
          CREATE TABLE purchase_details (
            id TEXT NOT NULL PRIMARY KEY,
            purchase_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            sku_snapshot TEXT NOT NULL,
            product_name_snapshot TEXT NOT NULL,
            unit_snapshot TEXT NOT NULL,
            quantity_milli_units INTEGER NOT NULL,
            unit_cost_minor_units INTEGER NOT NULL,
            discount_minor_units INTEGER NOT NULL DEFAULT 0,
            tax_minor_units INTEGER NOT NULL DEFAULT 0,
            total_minor_units INTEGER NOT NULL,
            FOREIGN KEY (purchase_id)
              REFERENCES purchases(id) ON DELETE RESTRICT,
            FOREIGN KEY (product_id)
              REFERENCES products(id) ON DELETE RESTRICT
          )
        ''');

        // Estas tablas ya existían en la versión 9.
        // Se incluyen porque los triggers de la versión 11 las consultan
        // al proteger recepciones y pagos de compras.
        db.execute('''
          CREATE TABLE inventory_movements (
            id TEXT NOT NULL PRIMARY KEY,
            product_id TEXT NOT NULL,
            movement_type TEXT NOT NULL,
            quantity_milli_units INTEGER NOT NULL,
            reason TEXT NOT NULL,
            reference TEXT,
            correction_of_id TEXT,
            created_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (product_id)
              REFERENCES products(id) ON DELETE RESTRICT,
            FOREIGN KEY (correction_of_id)
              REFERENCES inventory_movements(id) ON DELETE RESTRICT
          )
        ''');

        db.execute('''
          CREATE TABLE purchase_receipts (
            id TEXT NOT NULL PRIMARY KEY,
            purchase_id TEXT NOT NULL
              REFERENCES purchases(id) ON DELETE RESTRICT,
            received_at INTEGER NOT NULL,
            reference TEXT,
            notes TEXT,
            created_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE purchase_receipt_details (
            id TEXT NOT NULL PRIMARY KEY,
            receipt_id TEXT NOT NULL
              REFERENCES purchase_receipts(id) ON DELETE RESTRICT,
            purchase_detail_id TEXT NOT NULL
              REFERENCES purchase_details(id) ON DELETE RESTRICT,
            quantity_milli_units INTEGER NOT NULL,
            inventory_movement_id TEXT
              REFERENCES inventory_movements(id) ON DELETE RESTRICT
          )
        ''');

        db.execute('''
          CREATE TABLE supplier_payments (
            id TEXT NOT NULL PRIMARY KEY,
            purchase_id TEXT NOT NULL
              REFERENCES purchases(id) ON DELETE RESTRICT,
            amount_minor_units INTEGER NOT NULL,
            currency_code TEXT NOT NULL
              REFERENCES currencies(code),
            exchange_rate_to_base_snapshot TEXT NOT NULL,
            applied_amount_minor_units INTEGER NOT NULL,
            payment_date INTEGER NOT NULL,
            payment_method TEXT NOT NULL,
            reference TEXT,
            notes TEXT,
            created_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          INSERT INTO currencies (
            code, name, symbol, decimal_digits, is_active, is_base
          )
          VALUES ('CUP', 'Peso cubano', 'CUP', 2, 1, 1)
        ''');

        db.execute('''
          INSERT INTO suppliers (id, name)
          VALUES ('supplier-1', 'Proveedor de prueba')
        ''');

        db.execute('''
          INSERT INTO purchases (
            id,
            supplier_id,
            purchase_date,
            currency_code,
            exchange_rate_to_base_snapshot,
            subtotal_minor_units,
            discount_minor_units,
            tax_minor_units,
            total_minor_units,
            created_at
          )
          VALUES (
            'purchase-1',
            'supplier-1',
            $timestamp,
            'CUP',
            '1',
            10000,
            1000,
            1800,
            10800,
            $timestamp
          )
        ''');

        // Detalle histórico creado antes de la versión 10.
        db.execute('''
          INSERT INTO purchase_details (
            id,
            purchase_id,
            product_id,
            sku_snapshot,
            product_name_snapshot,
            unit_snapshot,
            quantity_milli_units,
            unit_cost_minor_units,
            discount_minor_units,
            tax_minor_units,
            total_minor_units
          )
          VALUES (
            'detail-1',
            'purchase-1',
            'product-1',
            'SKU-001',
            'Producto histórico',
            'unidad',
            2000,
            5000,
            1000,
            1800,
            10800
          )
        ''');

        db.execute('PRAGMA user_version = 9');
      },
    );

    final database = AppDatabase.forTesting(executor);

    try {
      // Esta consulta fuerza la apertura y migración.
      final details = await database.customSelect('''
        SELECT *
        FROM purchase_details
        WHERE id = 'detail-1'
      ''').get();

      expect(details, hasLength(1));

      final historicalDetail = details.single;

      // Los datos históricos deben permanecer intactos.
      expect(historicalDetail.read<String>('id'), 'detail-1');
      expect(historicalDetail.read<String>('purchase_id'), 'purchase-1');
      expect(historicalDetail.read<String>('product_id'), 'product-1');
      expect(historicalDetail.read<String>('sku_snapshot'), 'SKU-001');
      expect(
        historicalDetail.read<String>('product_name_snapshot'),
        'Producto histórico',
      );
      expect(historicalDetail.read<int>('quantity_milli_units'), 2000);
      expect(historicalDetail.read<int>('unit_cost_minor_units'), 5000);
      expect(historicalDetail.read<int>('discount_minor_units'), 1000);
      expect(historicalDetail.read<int>('tax_minor_units'), 1800);
      expect(historicalDetail.read<int>('total_minor_units'), 10800);

      // Los registros anteriores reciben valores compatibles.
      expect(historicalDetail.read<String>('discount_type'), 'fixed');
      expect(historicalDetail.read<String>('tax_type'), 'fixed');
      expect(historicalDetail.data['discount_rate'], isNull);
      expect(historicalDetail.data['tax_rate'], isNull);

      // La cabecera histórica debe conservar sus importes.
      final purchase = await database.customSelect('''
        SELECT
          subtotal_minor_units,
          discount_minor_units,
          tax_minor_units,
          total_minor_units,
          status,
          confirmed_at,
          cancelled_at,
          cancellation_reason
        FROM purchases
        WHERE id = 'purchase-1'
      ''').getSingle();

      expect(purchase.read<int>('subtotal_minor_units'), 10000);
      expect(purchase.read<int>('discount_minor_units'), 1000);
      expect(purchase.read<int>('tax_minor_units'), 1800);
      expect(purchase.read<int>('total_minor_units'), 10800);

      // Las compras existentes deben migrarse como confirmadas.
      expect(purchase.read<String>('status'), 'confirmed');
      expect(purchase.read<int>('confirmed_at'), timestamp);
      expect(purchase.data['cancelled_at'], isNull);
      expect(purchase.data['cancellation_reason'], isNull);

      // Creamos una compra nueva en borrador.
      // El estado draft se establece mediante el valor predeterminado.
      await database.customStatement('''
        INSERT INTO purchases (
          id,
          supplier_id,
          purchase_date,
          currency_code,
          exchange_rate_to_base_snapshot,
          subtotal_minor_units,
          discount_minor_units,
          tax_minor_units,
          total_minor_units,
          created_at
        )
        VALUES (
          'purchase-2',
          'supplier-1',
          $timestamp,
          'CUP',
          '1',
          5000,
          500,
          900,
          5400,
          $timestamp
        )
      ''');

      // Verificamos el estado inicial de la nueva compra.
      final draftPurchase = await database.customSelect('''
        SELECT
          status,
          confirmed_at,
          cancelled_at,
          cancellation_reason
        FROM purchases
        WHERE id = 'purchase-2'
      ''').getSingle();

      expect(draftPurchase.read<String>('status'), 'draft');
      expect(draftPurchase.data['confirmed_at'], isNull);
      expect(draftPurchase.data['cancelled_at'], isNull);
      expect(draftPurchase.data['cancellation_reason'], isNull);

      // Los nuevos detalles pueden conservar porcentajes.
      // Se insertan en purchase-2 porque purchase-1 ya está confirmada.
      await database.customStatement('''
        INSERT INTO purchase_details (
          id,
          purchase_id,
          product_id,
          sku_snapshot,
          product_name_snapshot,
          unit_snapshot,
          quantity_milli_units,
          unit_cost_minor_units,
          discount_minor_units,
          discount_type,
          discount_rate,
          tax_minor_units,
          tax_type,
          tax_rate,
          total_minor_units
        )
        VALUES (
          'detail-2',
          'purchase-2',
          'product-1',
          'SKU-001',
          'Producto histórico',
          'unidad',
          1000,
          5000,
          500,
          'percentage',
          '10',
          900,
          'percentage',
          '20',
          5400
        )
      ''');

      final newDetail = await database.customSelect('''
        SELECT
          discount_type,
          discount_rate,
          tax_type,
          tax_rate
        FROM purchase_details
        WHERE id = 'detail-2'
      ''').getSingle();

      expect(newDetail.read<String>('discount_type'), 'percentage');
      expect(newDetail.read<String>('discount_rate'), '10');
      expect(newDetail.read<String>('tax_type'), 'percentage');
      expect(newDetail.read<String>('tax_rate'), '20');

      // Las relaciones deben continuar siendo válidas.
      final foreignKeyViolations = await database
          .customSelect('PRAGMA foreign_key_check')
          .get();

      expect(foreignKeyViolations, isEmpty);

      // La versión debe quedar actualizada.
      final versionRow = await database
          .customSelect('PRAGMA user_version')
          .getSingle();

      expect(versionRow.read<int>('user_version'), 23);
    } finally {
      await database.close();
    }
  }

  Future<void> verifyMigrationFrom11To21() async {
    const timestamp = 1735689600000;

    final executor = NativeDatabase.memory(
      setup: (db) {
        db.execute('PRAGMA foreign_keys = ON');

        db.execute('''
          CREATE TABLE currencies (
            code TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            symbol TEXT NOT NULL,
            decimal_digits INTEGER NOT NULL DEFAULT 2,
            is_active INTEGER NOT NULL DEFAULT 1,
            is_base INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE products (
            id TEXT NOT NULL PRIMARY KEY,
            sku TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            description TEXT,
            category TEXT,
            unit TEXT NOT NULL DEFAULT 'unidad',
            track_inventory INTEGER NOT NULL DEFAULT 1,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        // La tabla de saldos ya existe en la versión 11.
        db.execute('''
          CREATE TABLE inventory_balances (
            product_id TEXT NOT NULL PRIMARY KEY,
            quantity_milli_units INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (product_id)
              REFERENCES products(id) ON DELETE RESTRICT
          )
        ''');

        db.execute('''
          CREATE TABLE suppliers (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            tax_id TEXT,
            phone TEXT,
            email TEXT,
            address TEXT,
            notes TEXT,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE exchange_rates (
            id TEXT NOT NULL PRIMARY KEY,
            currency_code TEXT NOT NULL,
            rate_to_base TEXT NOT NULL,
            effective_at INTEGER NOT NULL,
            created_by_user_id TEXT,
            created_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (currency_code)
              REFERENCES currencies(code)
          )
        ''');

        db.execute('''
          CREATE TABLE purchases (
            id TEXT NOT NULL PRIMARY KEY,
            supplier_id TEXT NOT NULL,
            document_number TEXT,
            purchase_date INTEGER NOT NULL,
            currency_code TEXT NOT NULL,
            exchange_rate_to_base_snapshot TEXT NOT NULL,
            subtotal_minor_units INTEGER NOT NULL,
            discount_minor_units INTEGER NOT NULL DEFAULT 0,
            tax_minor_units INTEGER NOT NULL DEFAULT 0,
            total_minor_units INTEGER NOT NULL,
            notes TEXT,
            status TEXT NOT NULL DEFAULT 'draft',
            confirmed_at INTEGER,
            cancelled_at INTEGER,
            cancellation_reason TEXT,
            created_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (supplier_id)
              REFERENCES suppliers(id) ON DELETE RESTRICT,
            FOREIGN KEY (currency_code)
              REFERENCES currencies(code)
          )
        ''');

        db.execute('''
          CREATE TABLE purchase_details (
            id TEXT NOT NULL PRIMARY KEY,
            purchase_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            sku_snapshot TEXT NOT NULL,
            product_name_snapshot TEXT NOT NULL,
            unit_snapshot TEXT NOT NULL,
            quantity_milli_units INTEGER NOT NULL,
            unit_cost_minor_units INTEGER NOT NULL,
            discount_minor_units INTEGER NOT NULL DEFAULT 0,
            discount_type TEXT NOT NULL DEFAULT 'fixed',
            discount_rate TEXT,
            tax_minor_units INTEGER NOT NULL DEFAULT 0,
            tax_type TEXT NOT NULL DEFAULT 'fixed',
            tax_rate TEXT,
            total_minor_units INTEGER NOT NULL,
            FOREIGN KEY (purchase_id)
              REFERENCES purchases(id) ON DELETE RESTRICT,
            FOREIGN KEY (product_id)
              REFERENCES products(id) ON DELETE RESTRICT
          )
        ''');

        db.execute('''
          CREATE TABLE inventory_movements (
            id TEXT NOT NULL PRIMARY KEY,
            product_id TEXT NOT NULL,
            movement_type TEXT NOT NULL,
            quantity_milli_units INTEGER NOT NULL,
            reason TEXT NOT NULL,
            reference TEXT,
            correction_of_id TEXT,
            created_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (product_id)
              REFERENCES products(id) ON DELETE RESTRICT,
            FOREIGN KEY (correction_of_id)
              REFERENCES inventory_movements(id) ON DELETE RESTRICT
          )
        ''');

        db.execute('''
          CREATE TABLE purchase_receipts (
            id TEXT NOT NULL PRIMARY KEY,
            purchase_id TEXT NOT NULL
              REFERENCES purchases(id) ON DELETE RESTRICT,
            received_at INTEGER NOT NULL,
            reference TEXT,
            notes TEXT,
            created_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          CREATE TABLE purchase_receipt_details (
            id TEXT NOT NULL PRIMARY KEY,
            receipt_id TEXT NOT NULL
              REFERENCES purchase_receipts(id) ON DELETE RESTRICT,
            purchase_detail_id TEXT NOT NULL
              REFERENCES purchase_details(id) ON DELETE RESTRICT,
            quantity_milli_units INTEGER NOT NULL,
            inventory_movement_id TEXT
              REFERENCES inventory_movements(id) ON DELETE RESTRICT
          )
        ''');

        db.execute('''
          CREATE TABLE supplier_payments (
            id TEXT NOT NULL PRIMARY KEY,
            purchase_id TEXT NOT NULL
              REFERENCES purchases(id) ON DELETE RESTRICT,
            amount_minor_units INTEGER NOT NULL,
            currency_code TEXT NOT NULL
              REFERENCES currencies(code),
            exchange_rate_to_base_snapshot TEXT NOT NULL,
            applied_amount_minor_units INTEGER NOT NULL,
            payment_date INTEGER NOT NULL,
            payment_method TEXT NOT NULL,
            reference TEXT,
            notes TEXT,
            created_at INTEGER NOT NULL DEFAULT 0
          )
        ''');

        db.execute('''
          INSERT INTO currencies (
            code,
            name,
            symbol,
            decimal_digits,
            is_active,
            is_base
          )
          VALUES ('CUP', 'Peso cubano', 'CUP', 2, 1, 1)
        ''');

        db.execute('''
          INSERT INTO suppliers (id, name)
          VALUES ('supplier-1', 'Proveedor histórico')
        ''');

        db.execute('''
          INSERT INTO products (id, sku, name)
          VALUES ('product-1', 'SKU-001', 'Producto histórico')
        ''');

        // El producto ya existe y controla inventario.
        // Su saldo histórico inicial es cero.
        db.execute('''
          INSERT INTO inventory_balances (
            product_id,
            quantity_milli_units,
            updated_at
          )
          VALUES ('product-1', 0, 0)
        ''');

        db.execute('''
          INSERT INTO purchases (
            id,
            supplier_id,
            purchase_date,
            currency_code,
            exchange_rate_to_base_snapshot,
            subtotal_minor_units,
            discount_minor_units,
            tax_minor_units,
            total_minor_units,
            status,
            confirmed_at,
            created_at
          )
          VALUES (
            'purchase-1',
            'supplier-1',
            $timestamp,
            'CUP',
            '1',
            10000,
            0,
            0,
            10000,
            'confirmed',
            $timestamp,
            $timestamp
          )
        ''');

        db.execute('PRAGMA user_version = 11');
      },
    );

    final database = AppDatabase.forTesting(executor);

    try {
      // Fuerza la apertura y migración.
      final customersTable = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'table'
          AND name = 'customers'
      ''').get();

      expect(customersTable, hasLength(1));

      // Comprueba que el índice único existe.
      final indexes = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'index'
          AND name = 'unique_customer_document'
      ''').get();

      expect(indexes, hasLength(1));

      // Cliente individual válido.
      await database.customStatement('''
        INSERT INTO customers (
          id,
          customer_type,
          name,
          document_type,
          document_number
        )
        VALUES (
          'customer-1',
          'individual',
          'Cliente individual',
          'CI',
          '123456'
        )
      ''');

      // Empresa válida sin documento.
      await database.customStatement('''
        INSERT INTO customers (
          id,
          customer_type,
          name
        )
        VALUES (
          'customer-2',
          'business',
          'Empresa de prueba'
        )
      ''');

      // No debe aceptar documentos duplicados.
      await expectLater(
        database.customStatement('''
          INSERT INTO customers (
            id,
            customer_type,
            name,
            document_type,
            document_number
          )
          VALUES (
            'customer-3',
            'individual',
            'Otro cliente',
            'CI',
            '123456'
          )
        '''),
        throwsA(anything),
      );

      // No debe aceptar tipos desconocidos.
      await expectLater(
        database.customStatement('''
          INSERT INTO customers (
            id,
            customer_type,
            name
          )
          VALUES (
            'customer-invalid-type',
            'unknown',
            'Cliente inválido'
          )
        '''),
        throwsA(anything),
      );

      // No debe aceptar nombres vacíos.
      await expectLater(
        database.customStatement('''
          INSERT INTO customers (
            id,
            customer_type,
            name
          )
          VALUES (
            'customer-invalid-name',
            'individual',
            '   '
          )
        '''),
        throwsA(anything),
      );

      // Tipo y número de documento deben proporcionarse juntos.
      await expectLater(
        database.customStatement('''
          INSERT INTO customers (
            id,
            customer_type,
            name,
            document_type
          )
          VALUES (
            'customer-invalid-document',
            'individual',
            'Cliente inválido',
            'CI'
          )
        '''),
        throwsA(anything),
      );

      // La protección también debe actuar al actualizar.
      await expectLater(
        database.customStatement('''
          UPDATE customers
          SET customer_type = 'unknown'
          WHERE id = 'customer-1'
        '''),
        throwsA(anything),
      );

      // Los dos clientes válidos deben conservarse.
      final customers = await database.customSelect('''
        SELECT id, customer_type, name
        FROM customers
        ORDER BY id
      ''').get();

      expect(customers, hasLength(2));
      expect(customers.first.read<String>('id'), 'customer-1');
      expect(customers.last.read<String>('id'), 'customer-2');

      // Comprueba las validaciones de pagos instaladas por la migración.
      await database.customStatement('''
        INSERT INTO sales (
          id,
          sale_date,
          currency_code,
          exchange_rate_to_base_snapshot,
          subtotal_minor_units,
          total_minor_units,
          payment_type,
          status
        )
        VALUES (
          'sale-payment-test',
          $timestamp,
          'CUP',
          '1',
          10000,
          10000,
          'credit',
          'draft'
        )
      ''');

      // Agrega un detalle mientras la venta sigue en borrador.
      await database.customStatement('''
        INSERT INTO sale_details (
          id,
          sale_id,
          product_id,
          sku_snapshot,
          product_name_snapshot,
          unit_snapshot,
          quantity_milli_units,
          unit_price_minor_units,
          total_minor_units
        )
        VALUES (
          'sale-detail-payment-test',
          'sale-payment-test',
          'product-1',
          'SKU-001',
          'Producto histórico',
          'unidad',
          1000,
          10000,
          10000
        )
      ''');

      // Confirma la venta después de agregar el detalle.
      await database.customStatement('''
        UPDATE sales
        SET
          status = 'confirmed',
          confirmed_at = $timestamp
        WHERE id = 'sale-payment-test'
      ''');

      // Un pago válido debe ser aceptado.
      await database.customStatement('''
        INSERT INTO sale_payments (
          id,
          sale_id,
          amount_minor_units,
          currency_code,
          exchange_rate_to_base_snapshot,
          applied_amount_minor_units,
          payment_date,
          payment_method
        )
        VALUES (
          'payment-valid',
          'sale-payment-test',
          4000,
          'CUP',
          '1',
          4000,
          $timestamp,
          'cash'
        )
      ''');

      // No debe permitir aplicar más que el saldo pendiente (6000).
      await expectLater(
        database.customStatement('''
          INSERT INTO sale_payments (
            id,
            sale_id,
            amount_minor_units,
            currency_code,
            exchange_rate_to_base_snapshot,
            applied_amount_minor_units,
            payment_date,
            payment_method
          )
          VALUES (
            'payment-overdue',
            'sale-payment-test',
            7000,
            'CUP',
            '1',
            6001,
            $timestamp,
            'cash'
          )
        '''),
        throwsA(anything),
      );

      // No debe aceptar un importe total igual a cero.
      await expectLater(
        database.customStatement('''
          INSERT INTO sale_payments (
            id,
            sale_id,
            amount_minor_units,
            currency_code,
            exchange_rate_to_base_snapshot,
            applied_amount_minor_units,
            payment_date,
            payment_method
          )
          VALUES (
            'payment-zero-amount',
            'sale-payment-test',
            0,
            'CUP',
            '1',
            1000,
            $timestamp,
            'cash'
          )
        '''),
        throwsA(anything),
      );

      // No debe aceptar un importe aplicado igual a cero.
      await expectLater(
        database.customStatement('''
          INSERT INTO sale_payments (
            id,
            sale_id,
            amount_minor_units,
            currency_code,
            exchange_rate_to_base_snapshot,
            applied_amount_minor_units,
            payment_date,
            payment_method
          )
          VALUES (
            'payment-zero-applied',
            'sale-payment-test',
            1000,
            'CUP',
            '1',
            0,
            $timestamp,
            'cash'
          )
        '''),
        throwsA(anything),
      );


      // SQLite no debe aceptar REAL en el importe recibido.
      await expectLater(
        database.customStatement('''
          INSERT INTO sale_payments (
            id, sale_id, amount_minor_units, currency_code,
            exchange_rate_to_base_snapshot, applied_amount_minor_units,
            payment_date, payment_method
          )
          VALUES (
            'payment-real-amount', 'sale-payment-test', 1000.5, 'CUP',
            '1', 1000, $timestamp, 'cash'
          )
        '''),
        throwsA(anything),
      );

      // SQLite tampoco debe aceptar REAL en el importe aplicado.
      await expectLater(
        database.customStatement('''
          INSERT INTO sale_payments (
            id, sale_id, amount_minor_units, currency_code,
            exchange_rate_to_base_snapshot, applied_amount_minor_units,
            payment_date, payment_method
          )
          VALUES (
            'payment-real-applied', 'sale-payment-test', 1000, 'CUP',
            '1', 1000.5, $timestamp, 'cash'
          )
        '''),
        throwsA(anything),
      );

      // Los pagos registrados deben ser inmutables también después
      // de migrar una base de datos existente.
      await expectLater(
        database.customStatement('''
          UPDATE sale_payments
          SET amount_minor_units = 3000
          WHERE id = 'payment-valid'
        '''),
        throwsA(anything),
      );

      await expectLater(
        database.customStatement('''
          DELETE FROM sale_payments
          WHERE id = 'payment-valid'
        '''),
        throwsA(anything),
      );


      // El pago válido debe conservarse y los rechazados no deben insertarse.
      final payments = await database.customSelect('''
        SELECT id, applied_amount_minor_units
        FROM sale_payments
        WHERE sale_id = 'sale-payment-test'
      ''').get();

      expect(payments, hasLength(1));
      expect(payments.single.read<String>('id'), 'payment-valid');
      expect(payments.single.read<int>('applied_amount_minor_units'), 4000);

      // Comprueba integridad referencial.
      final foreignKeyViolations = await database
          .customSelect('PRAGMA foreign_key_check')
          .get();

      expect(foreignKeyViolations, isEmpty);

      // Comprueba versión final.
      final versionRow = await database
          .customSelect('PRAGMA user_version')
          .getSingle();

      expect(versionRow.read<int>('user_version'), 23);
    } finally {
      await database.close();
    }
  }

  test('migra correctamente de version 7 a 21', verifyMigrationFrom7To21);

  test('migra correctamente de version 9 a 21', verifyMigrationFrom9To21);

  test('migra correctamente de version 11 a 21', verifyMigrationFrom11To21);

  test('crea la estructura de ventas en una base de datos nueva', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    try {
      // Fuerza la apertura y creación del esquema.
      final tables = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'table'
      ''').get();

      final tableNames = tables.map((row) => row.read<String>('name')).toSet();

      expect(
        tableNames,
        containsAll({'sales', 'sale_details', 'sale_payments', 'sale_refunds'}),
      );

      final saleColumns = await database
          .customSelect('PRAGMA table_info(sales)')
          .get();
      final saleColumnNames = saleColumns
          .map((row) => row.read<String>('name'))
          .toSet();

      expect(
        saleColumnNames,
        containsAll({
          'customer_id',
          'currency_code',
          'exchange_rate_to_base_snapshot',
          'payment_type',
          'status',
          'total_minor_units',
        }),
      );

      final detailColumns = await database
          .customSelect('PRAGMA table_info(sale_details)')
          .get();
      final detailColumnNames = detailColumns
          .map((row) => row.read<String>('name'))
          .toSet();

      expect(
        detailColumnNames,
        containsAll({
          'sale_id',
          'product_id',
          'sku_snapshot',
          'quantity_milli_units',
          'unit_price_minor_units',
          'inventory_movement_id',
        }),
      );

      final paymentColumns = await database
          .customSelect('PRAGMA table_info(sale_payments)')
          .get();
      final paymentColumnNames = paymentColumns
          .map((row) => row.read<String>('name'))
          .toSet();

      expect(
        paymentColumnNames,
        containsAll({
          'sale_id',
          'amount_minor_units',
          'currency_code',
          'exchange_rate_to_base_snapshot',
          'applied_amount_minor_units',
          'payment_date',
          'payment_method',
        }),
      );

      final versionRow = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(versionRow.read<int>('user_version'), 23);

      final salesTriggers = await database.customSelect('''
        SELECT name FROM sqlite_master
        WHERE type = 'trigger' AND name IN (
          'prevent_confirmed_sale_update',
          'prevent_confirmed_sale_delete',
          'validate_sale_confirmation',
          'validate_sale_cancellation',
          'validate_sale_detail_insert',
          'validate_sale_detail_update',
          'validate_sale_detail_delete',
          'validate_sale_payment_insert',
          'prevent_sale_payment_update',
          'prevent_sale_payment_delete'
        )
      ''').get();
      expect(salesTriggers, hasLength(10));

      final refundColumns = await database
          .customSelect('PRAGMA table_info(sale_refunds)')
          .get();
      final refundColumnNames = refundColumns
          .map((row) => row.read<String>('name'))
          .toSet();
      expect(
        refundColumnNames,
        containsAll({
          'id',
          'sale_id',
          'amount_minor_units',
          'currency_code',
          'exchange_rate_to_base_snapshot',
          'applied_amount_minor_units',
          'refund_date',
          'refund_method',
          'reference',
          'notes',
          'created_at',
        }),
      );

      final refundTriggers = await database.customSelect('''
        SELECT name FROM sqlite_master
        WHERE type = 'trigger' AND name IN (
          'validate_sale_refund_insert',
          'prevent_sale_refund_update',
          'prevent_sale_refund_delete'
        )
      ''').get();
      expect(refundTriggers, hasLength(3));

      final refundIndex = await database.customSelect('''
        SELECT name FROM sqlite_master
        WHERE type = 'index'
          AND name = 'idx_sale_refunds_sale_date'
      ''').get();
      expect(refundIndex, hasLength(1));

      final foreignKeyViolations = await database
          .customSelect('PRAGMA foreign_key_check')
          .get();
      expect(foreignKeyViolations, isEmpty);
    } finally {
      await database.close();
    }
  });
  test('migra ventas confirmadas de la versión 16 a la 21', () async {
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'sales_migration_test_',
    );
    final databaseFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}migration.sqlite',
    );

    final confirmedAt = DateTime(2026, 1, 10, 12);
    final paymentDate = DateTime(2026, 1, 10, 13);

    var database = AppDatabase.forTesting(NativeDatabase(databaseFile));

    try {
      // Prepara los datos históricos con el esquema actual.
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
          .into(database.sales)
          .insert(
            SalesCompanion.insert(
              id: 'sale-migration-1',
              saleDate: DateTime(2026, 1, 10),
              currencyCode: 'CUP',
              exchangeRateToBaseSnapshot: '1',
              subtotalMinorUnits: 10000,
              totalMinorUnits: 10000,
              paymentType: 'cash',
              status: const Value('confirmed'),
              confirmedAt: Value(confirmedAt),
            ),
          );

      await database
          .into(database.salePayments)
          .insert(
            SalePaymentsCompanion.insert(
              id: 'payment-migration-1',
              saleId: 'sale-migration-1',
              amountMinorUnits: 2500,
              currencyCode: 'CUP',
              exchangeRateToBaseSnapshot: '1',
              appliedAmountMinorUnits: 2500,
              paymentDate: paymentDate,
              paymentMethod: 'cash',
            ),
          );

      // Simula la protección que existía en la versión 16.
      await database.customStatement('''
        DROP TRIGGER IF EXISTS validate_sale_cancellation
      ''');

      await database.customStatement('''
        DROP TRIGGER IF EXISTS prevent_confirmed_sale_update
      ''');

      await database.customStatement('''
        CREATE TRIGGER prevent_confirmed_sale_update
        BEFORE UPDATE ON sales
        WHEN OLD.status <> 'draft'
        BEGIN
          SELECT RAISE(
            ABORT,
            'Solo se pueden modificar ventas en borrador'
          );
        END
      ''');

      await database.customStatement('PRAGMA user_version = 16');

      await database.close();

      // Reabre el archivo: Drift debe ejecutar las migraciones pendientes hasta la versión 20.
      database = AppDatabase.forTesting(NativeDatabase(databaseFile));

      final versionRow = await database
          .customSelect('PRAGMA user_version')
          .getSingle();

      expect(versionRow.read<int>('user_version'), 23);

      // Comprueba que la venta y el pago históricos siguen intactos.
      final sale = await (database.select(
        database.sales,
      )..where((row) => row.id.equals('sale-migration-1'))).getSingle();

      expect(sale.status, 'confirmed');
      expect(sale.confirmedAt, confirmedAt);
      expect(sale.totalMinorUnits, 10000);
      expect(sale.cancelledAt, isNull);
      expect(sale.cancellationReason, isNull);

      final payment = await (database.select(
        database.salePayments,
      )..where((row) => row.id.equals('payment-migration-1'))).getSingle();

      expect(payment.saleId, 'sale-migration-1');
      expect(payment.amountMinorUnits, 2500);
      expect(payment.appliedAmountMinorUnits, 2500);

      // La versión 17 permite la cancelación controlada.
      await (database.update(
        database.sales,
      )..where((row) => row.id.equals('sale-migration-1'))).write(
        SalesCompanion(
          status: const Value('cancelled'),
          cancelledAt: Value(DateTime(2026, 1, 11, 10)),
          cancellationReason: const Value('Cancelación de prueba'),
        ),
      );

      final cancelledSale = await (database.select(
        database.sales,
      )..where((row) => row.id.equals('sale-migration-1'))).getSingle();

      expect(cancelledSale.status, 'cancelled');
      expect(cancelledSale.cancellationReason, 'Cancelación de prueba');
      expect(cancelledSale.totalMinorUnits, 10000);

      // No permite una segunda cancelación.
      await expectLater(
        (database.update(
          database.sales,
        )..where((row) => row.id.equals('sale-migration-1'))).write(
          SalesCompanion(
            status: const Value('cancelled'),
            cancelledAt: Value(DateTime(2026, 1, 12)),
            cancellationReason: const Value('Segundo intento'),
          ),
        ),
        throwsA(anything),
      );

      // No permite modificar el historial de una venta cancelada.
      await expectLater(
        (database.update(database.sales)
              ..where((row) => row.id.equals('sale-migration-1')))
            .write(const SalesCompanion(totalMinorUnits: Value(9000))),
        throwsA(anything),
      );

      // No permite registrar nuevos pagos después de cancelar.
      await expectLater(
        database
            .into(database.salePayments)
            .insert(
              SalePaymentsCompanion.insert(
                id: 'payment-migration-2',
                saleId: 'sale-migration-1',
                amountMinorUnits: 1000,
                currencyCode: 'CUP',
                exchangeRateToBaseSnapshot: '1',
                appliedAmountMinorUnits: 1000,
                paymentDate: DateTime(2026, 1, 12),
                paymentMethod: 'cash',
              ),
            ),
        throwsA(anything),
      );

      // Los pagos históricos siguen siendo inmutables.
      await expectLater(
        (database.update(database.salePayments)
              ..where((row) => row.id.equals('payment-migration-1')))
            .write(const SalePaymentsCompanion(amountMinorUnits: Value(3000))),
        throwsA(anything),
      );

      await expectLater(
        (database.delete(
          database.salePayments,
        )..where((row) => row.id.equals('payment-migration-1'))).go(),
        throwsA(anything),
      );

      final remainingPayments = await database
          .select(database.salePayments)
          .get();

      expect(remainingPayments, hasLength(1));
      expect(remainingPayments.single.amountMinorUnits, 2500);
    } finally {
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('instala las protecciones pendientes al migrar de 17 a 21', () async {
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'receipt_inventory_link_migration_test_',
    );
    final databaseFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}migration.sqlite',
    );

    var database = AppDatabase.forTesting(NativeDatabase(databaseFile));

    try {
      await database.customStatement('''
        DROP TRIGGER IF EXISTS
        validate_purchase_receipt_detail_inventory_link
      ''');

      await database.customStatement('PRAGMA user_version = 17');
      await database.close();

      database = AppDatabase.forTesting(NativeDatabase(databaseFile));

      final versionRow = await database
          .customSelect('PRAGMA user_version')
          .getSingle();

      expect(versionRow.read<int>('user_version'), 23);

      final trigger = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'trigger'
          AND name = 'validate_purchase_receipt_detail_inventory_link'
      ''').get();

      expect(trigger, hasLength(1));
      expect(
        trigger.single.read<String>('name'),
        'validate_purchase_receipt_detail_inventory_link',
      );
    } finally {
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test(
    'protege unidad y control de inventario al migrar de version 18 a 21',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'product_inventory_configuration_migration_test_',
      );
      final databaseFile = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}migration.sqlite',
      );

      var database = AppDatabase.forTesting(NativeDatabase(databaseFile));

      try {
        // Fuerza la creación del esquema y prepara datos equivalentes
        // a una base que ya tenía productos antes de la versión 19.
        await database.select(database.products).get();

        await database.customStatement('''
        INSERT INTO products (id, sku, name, unit, track_inventory)
        VALUES
          ('tracked-history', 'SKU-HISTORY', 'Con movimientos', 'unidad', 1),
          ('tracked-zero', 'SKU-ZERO', 'Saldo cero', 'unidad', 1),
          ('tracked-balance', 'SKU-BALANCE', 'Saldo distinto de cero', 'unidad', 1),
          ('no-history', 'SKU-NEW', 'Sin historial', 'unidad', 0)
      ''');

        await database.customStatement('''
        INSERT INTO inventory_movements (
          id,
          product_id,
          movement_type,
          quantity_milli_units,
          reason
        )
        VALUES
          (
            'movement-history',
            'tracked-history',
            'entry',
            1000,
            'Entrada histórica'
          ),
          (
            'movement-balance',
            'tracked-balance',
            'entry',
            500,
            'Entrada histórica'
          )
      ''');

        // Simula la base de datos de la versión 18, que aún no tenía
        // el trigger de protección de configuración del producto.
        await database.customStatement('''
        DROP TRIGGER IF EXISTS
        prevent_product_inventory_configuration_change
      ''');

        await database.customStatement('PRAGMA user_version = 18');
        await database.close();

        // La reapertura debe instalar las protecciones pendientes.
        database = AppDatabase.forTesting(NativeDatabase(databaseFile));

        final version = await database
            .customSelect('PRAGMA user_version')
            .getSingle();

        expect(version.read<int>('user_version'), 23);

        final trigger = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'trigger'
          AND name = 'prevent_product_inventory_configuration_change'
      ''').get();

        expect(trigger, hasLength(1));

        // Un movimiento histórico bloquea el cambio de unidad.
        await expectLater(
          database.customStatement('''
          UPDATE products
          SET unit = 'kg'
          WHERE id = 'tracked-history'
        '''),
          throwsA(anything),
        );

        // También bloquea activar o desactivar el control de inventario.
        await expectLater(
          database.customStatement('''
          UPDATE products
          SET track_inventory = 0
          WHERE id = 'tracked-history'
        '''),
          throwsA(anything),
        );

        // Y bloquea cambios simultáneos de ambos campos.
        await expectLater(
          database.customStatement('''
          UPDATE products
          SET unit = 'kg', track_inventory = 0
          WHERE id = 'tracked-history'
        '''),
          throwsA(anything),
        );

        // El saldo distinto de cero también protege el producto.
        await expectLater(
          database.customStatement('''
          UPDATE products
          SET unit = 'kg'
          WHERE id = 'tracked-balance'
        '''),
          throwsA(anything),
        );

        // Los cambios descriptivos siguen permitidos con historial.
        await database.customStatement('''
        UPDATE products
        SET name = 'Nombre actualizado'
        WHERE id = 'tracked-history'
      ''');

        final updatedName = await database.customSelect('''
        SELECT name
        FROM products
        WHERE id = 'tracked-history'
      ''').getSingle();

        expect(updatedName.read<String>('name'), 'Nombre actualizado');

        // Una fila de saldo inicial en cero no cuenta como actividad.
        await database.customStatement('''
        UPDATE products
        SET unit = 'caja'
        WHERE id = 'tracked-zero'
      ''');

        await database.customStatement('''
        UPDATE products
        SET track_inventory = 0
        WHERE id = 'tracked-zero'
      ''');

        // Un cambio que no modifica realmente los valores también se permite.
        await database.customStatement('''
        UPDATE products
        SET unit = 'unidad'
        WHERE id = 'tracked-history'
      ''');

        // Un producto sin historial puede activar el control de inventario.
        await database.customStatement('''
        UPDATE products
        SET track_inventory = 1
        WHERE id = 'no-history'
      ''');

        final initializedBalance = await database.customSelect('''
        SELECT quantity_milli_units
        FROM inventory_balances
        WHERE product_id = 'no-history'
      ''').getSingle();

        expect(initializedBalance.read<int>('quantity_milli_units'), 0);

        // Los saldos deben corresponder con los movimientos históricos.
        final balances = await database.customSelect('''
        SELECT
          b.product_id,
          b.quantity_milli_units
        FROM inventory_balances b
        ORDER BY b.product_id
      ''').get();

        final balanceByProduct = {
          for (final row in balances)
            row.read<String>('product_id'): row.read<int>(
              'quantity_milli_units',
            ),
        };

        expect(balanceByProduct['tracked-history'], 1000);
        expect(balanceByProduct['tracked-balance'], 500);
        expect(balanceByProduct['no-history'], 0);

        final foreignKeyViolations = await database
            .customSelect('PRAGMA foreign_key_check')
            .get();

        expect(foreignKeyViolations, isEmpty);
      } finally {
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

    test('migra el historial de devoluciones de la versión 19 a la 22', () async {
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'sale_refunds_migration_test_',
    );
    final databaseFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}migration.sqlite',
    );

    var database = AppDatabase.forTesting(NativeDatabase(databaseFile));

    try {
      // Prepara una venta confirmada y un pago que representan el historial
      // financiero existente en una base de datos de versión 19.
      await database.customStatement('''
        INSERT INTO currencies (code, name, symbol, is_base, is_active)
        VALUES ('CUP', 'Peso cubano', 'CUP', 1, 1)
      ''');

      await database.customStatement('''
        INSERT INTO sales (
          id, sale_date, currency_code, exchange_rate_to_base_snapshot,
          subtotal_minor_units, total_minor_units, payment_type,
          status, confirmed_at
        )
        VALUES (
          'sale-v19', 1768000000000, 'CUP', '1',
          10000, 10000, 'cash', 'confirmed', 1768000000000
        )
      ''');

      await database.customStatement('''
        INSERT INTO sale_payments (
          id, sale_id, amount_minor_units, currency_code,
          exchange_rate_to_base_snapshot, applied_amount_minor_units,
          payment_date, payment_method
        )
        VALUES (
          'payment-v19', 'sale-v19', 3000, 'CUP',
          '1', 3000, 1768000000000, 'cash'
        )
      ''');

      // Simula exactamente los elementos que aún no existían en v19.
      await database.customStatement(
        'DROP TRIGGER IF EXISTS validate_sale_refund_insert',
      );
      await database.customStatement(
        'DROP TRIGGER IF EXISTS prevent_sale_refund_update',
      );
      await database.customStatement(
        'DROP TRIGGER IF EXISTS prevent_sale_refund_delete',
      );
      await database.customStatement(
        'DROP INDEX IF EXISTS idx_sale_refunds_sale_date',
      );
      await database.customStatement('DROP TABLE IF EXISTS sale_refunds');
      await database.customStatement(
        'DROP TRIGGER IF EXISTS prevent_base_currency_change_after_history',
      );

      await database.customStatement('PRAGMA user_version = 19');
      await database.close();

      // Al reabrir, Drift debe ejecutar las migraciones pendientes.
      database = AppDatabase.forTesting(NativeDatabase(databaseFile));

      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();

      expect(version.read<int>('user_version'), 23);

      // La venta histórica debe conservarse.
      final sale = await (database.select(
        database.sales,
      )..where((row) => row.id.equals('sale-v19'))).getSingle();

      expect(sale.totalMinorUnits, 10000);
      expect(sale.status, 'confirmed');

      // El pago histórico debe conservarse.
      final payment = await (database.select(
        database.salePayments,
      )..where((row) => row.id.equals('payment-v19'))).getSingle();

      expect(payment.amountMinorUnits, 3000);
      expect(payment.appliedAmountMinorUnits, 3000);

      // La tabla de devoluciones debe existir.
      final refundTable = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'table'
          AND name = 'sale_refunds'
      ''').get();

      expect(refundTable, hasLength(1));

      // El índice de devoluciones debe existir.
      final refundIndex = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'index'
          AND name = 'idx_sale_refunds_sale_date'
      ''').get();

      expect(refundIndex, hasLength(1));

      // La migración debe instalar los tres triggers de integridad.
      final refundTriggers = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'trigger'
          AND name IN (
            'validate_sale_refund_insert',
            'prevent_sale_refund_update',
            'prevent_sale_refund_delete'
          )
      ''').get();

      expect(refundTriggers, hasLength(3));

      // ---------------------------------------------------------------
      // 1. Una venta confirmada no puede recibir devoluciones.
      // Esta comprobación debe realizarse ANTES de cancelar la venta.
      // ---------------------------------------------------------------

      await expectLater(
        database.customStatement('''
          INSERT INTO sale_refunds (
            id, sale_id, amount_minor_units, currency_code,
            exchange_rate_to_base_snapshot, applied_amount_minor_units,
            refund_date, refund_method
          )
          VALUES (
            'refund-not-cancelled', 'sale-v19', 1, 'CUP',
            '1', 1, 1768172800000, 'cash'
          )
        '''),
        throwsA(anything),
      );

      // La venta debe seguir confirmada después del intento rechazado.
      final saleAfterRejectedRefund = await database.customSelect('''
        SELECT status
        FROM sales
        WHERE id = 'sale-v19'
      ''').getSingle();

      expect(
        saleAfterRejectedRefund.read<String>('status'),
        'confirmed',
      );

      // ---------------------------------------------------------------
      // 2. Se cancela la venta para permitir las devoluciones.
      // ---------------------------------------------------------------

      await database.customStatement('''
        UPDATE sales
        SET status = 'cancelled',
            cancelled_at = 1768086400000,
            cancellation_reason = 'Cancelación para probar devolución'
        WHERE id = 'sale-v19'
      ''');

      // ---------------------------------------------------------------
      // 3. Se registra una devolución válida.
      // El pago histórico es 3000 y esta devolución es de 1000.
      // Quedará un saldo reembolsable de 2000.
      // ---------------------------------------------------------------

      await database.customStatement('''
        INSERT INTO sale_refunds (
          id, sale_id, amount_minor_units, currency_code,
          exchange_rate_to_base_snapshot, applied_amount_minor_units,
          refund_date, refund_method
        )
        VALUES (
          'refund-v20', 'sale-v19', 1000, 'CUP',
          '1', 1000, 1768172800000, 'cash'
        )
      ''');

      // ---------------------------------------------------------------
      // 4. El trigger debe rechazar una devolución superior al saldo.
      // Saldo restante: 3000 - 1000 = 2000.
      // ---------------------------------------------------------------

      await expectLater(
        database.customStatement('''
          INSERT INTO sale_refunds (
            id, sale_id, amount_minor_units, currency_code,
            exchange_rate_to_base_snapshot, applied_amount_minor_units,
            refund_date, refund_method
          )
          VALUES (
            'refund-over-balance', 'sale-v19', 2001, 'CUP',
            '1', 2001, 1768259200000, 'cash'
          )
        '''),
        throwsA(anything),
      );

      // ---------------------------------------------------------------
      // 5. El trigger debe rechazar importes no positivos.
      // ---------------------------------------------------------------

      for (final amount in [0, -100]) {
        await expectLater(
          database.customStatement('''
            INSERT INTO sale_refunds (
              id, sale_id, amount_minor_units, currency_code,
              exchange_rate_to_base_snapshot, applied_amount_minor_units,
              refund_date, refund_method
            )
            VALUES (
              'refund-invalid-amount-$amount',
              'sale-v19',
              $amount,
              'CUP',
              '1',
              1,
              1768259200000,
              'cash'
            )
          '''),
          throwsA(anything),
        );
      }

      // ---------------------------------------------------------------
      // 6. El trigger también debe rechazar cantidades aplicadas
      // iguales a cero o negativas.
      // ---------------------------------------------------------------

      for (final appliedAmount in [0, -100]) {
        await expectLater(
          database.customStatement('''
            INSERT INTO sale_refunds (
              id, sale_id, amount_minor_units, currency_code,
              exchange_rate_to_base_snapshot, applied_amount_minor_units,
              refund_date, refund_method
            )
            VALUES (
              'refund-invalid-applied-$appliedAmount',
              'sale-v19',
              100,
              'CUP',
              '1',
              $appliedAmount,
              1768259200000,
              'cash'
            )
          '''),
          throwsA(anything),
        );
      }

      // ---------------------------------------------------------------
      // 7. Los registros de devolución son inmutables.
      // ---------------------------------------------------------------

      await expectLater(
        database.customStatement('''
          UPDATE sale_refunds
          SET amount_minor_units = 2000
          WHERE id = 'refund-v20'
        '''),
        throwsA(anything),
      );

      await expectLater(
        database.customStatement('''
          DELETE FROM sale_refunds
          WHERE id = 'refund-v20'
        '''),
        throwsA(anything),
      );

      // ---------------------------------------------------------------
      // 8. Todos los intentos rechazados deben dejar intacto el historial.
      // ---------------------------------------------------------------

      final refunds = await database.select(database.saleRefunds).get();

      expect(refunds, hasLength(1));
      expect(refunds.single.id, 'refund-v20');
      expect(refunds.single.amountMinorUnits, 1000);
      expect(refunds.single.appliedAmountMinorUnits, 1000);

      final refundCount = await database.customSelect('''
        SELECT COUNT(*) AS total
        FROM sale_refunds
        WHERE sale_id = 'sale-v19'
      ''').getSingle();

      expect(refundCount.read<int>('total'), 1);

      // El pago histórico tampoco debe haberse alterado.
      final paymentAfterRefunds = await database.customSelect('''
        SELECT amount_minor_units, applied_amount_minor_units
        FROM sale_payments
        WHERE id = 'payment-v19'
      ''').getSingle();

      expect(paymentAfterRefunds.read<int>('amount_minor_units'), 3000);
      expect(
        paymentAfterRefunds.read<int>('applied_amount_minor_units'),
        3000,
      );

      // La integridad referencial debe permanecer intacta.
      final foreignKeyViolations = await database
          .customSelect('PRAGMA foreign_key_check')
          .get();

      expect(foreignKeyViolations, isEmpty);
    } finally {
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test(
    'migra de version 20 a 23 e instala las protecciones de saldos',
    () async {
      final (temporaryDirectory, databaseFile) =
          await createVersion20InventoryFixture(inconsistentBalance: false);

      final database = AppDatabase.forTesting(NativeDatabase(databaseFile));

      try {
        // Al acceder a la base se ejecuta la migración.
        await database.select(database.products).get();

        final version = await database
            .customSelect('PRAGMA user_version')
            .getSingle();

        expect(version.read<int>('user_version'), 23);

        // El saldo histórico debe conservarse.
        final balance = await database.customSelect('''
        SELECT quantity_milli_units
        FROM inventory_balances
        WHERE product_id = 'inventory-product'
      ''').getSingle();

        expect(balance.read<int>('quantity_milli_units'), 1000);

        // El movimiento histórico debe conservarse.
        final movementCount = await database.customSelect('''
        SELECT COUNT(*) AS total
        FROM inventory_movements
        WHERE product_id = 'inventory-product'
      ''').getSingle();

        expect(movementCount.read<int>('total'), 1);

        // Deben existir exactamente los tres triggers nuevos.
        final triggers = await database.customSelect('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'trigger'
          AND name IN (
            'validate_inventory_balance_insert',
            'validate_inventory_balance_update',
            'prevent_inventory_balance_delete'
          )
      ''').get();

        expect(triggers.map((row) => row.read<String>('name')).toSet(), {
          'validate_inventory_balance_insert',
          'validate_inventory_balance_update',
          'prevent_inventory_balance_delete',
        });

        // Producto sin control de inventario:
        // permite comprobar INSERT sin chocar con el saldo automático.
        await database.customStatement('''
        INSERT INTO products (
          id,
          sku,
          name,
          track_inventory
        )
        VALUES (
          'no-inventory-product',
          'SKU-NO-INVENTORY',
          'Producto sin inventario',
          0
        )
      ''');

        // INSERT: no permite crear un saldo que no coincide
        // con el historial de movimientos.
        await expectLater(
          database.customStatement('''
          INSERT INTO inventory_balances (
            product_id,
            quantity_milli_units
          )
          VALUES (
            'no-inventory-product',
            1
          )
        '''),
          throwsA(anything),
        );

        // UPDATE: no permite modificar directamente el saldo.
        await expectLater(
          database.customStatement('''
          UPDATE inventory_balances
          SET quantity_milli_units = 999
          WHERE product_id = 'inventory-product'
        '''),
          throwsA(anything),
        );

        // DELETE: no permite eliminar el saldo histórico.
        await expectLater(
          database.customStatement('''
          DELETE FROM inventory_balances
          WHERE product_id = 'inventory-product'
        '''),
          throwsA(anything),
        );

        // Las operaciones rechazadas no deben alterar el saldo.
        final finalBalance = await database.customSelect('''
        SELECT quantity_milli_units
        FROM inventory_balances
        WHERE product_id = 'inventory-product'
      ''').getSingle();

        expect(finalBalance.read<int>('quantity_milli_units'), 1000);
      } finally {
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test('rechaza la migracion de version 20 cuando el saldo no coincide '
      'con los movimientos', () async {
    final (temporaryDirectory, databaseFile) =
        await createVersion20InventoryFixture(inconsistentBalance: true);

    final database = AppDatabase.forTesting(NativeDatabase(databaseFile));

    try {
      // La validación de integridad debe abortar la migración.
      await expectLater(
        database.select(database.products).get(),
        throwsA(anything),
      );
    } finally {
      await database.close();
    }

    // Inspección directa con SQLite, sin ejecutar otra migración.
    final rawDatabase = sqlite3.sqlite3.open(databaseFile.path);

    try {
      final version =
          rawDatabase.select('PRAGMA user_version').first['user_version']
              as int;

      expect(version, 20);

      // La inconsistencia original debe seguir intacta:
      // no debe haberse reparado ni sobrescrito el saldo.
      final balance =
          rawDatabase.select('''
        SELECT quantity_milli_units
        FROM inventory_balances
        WHERE product_id = 'inventory-product'
      ''').first['quantity_milli_units']
              as int;

      expect(balance, 999);

      // El movimiento histórico tampoco debe haberse alterado.
      final movement = rawDatabase.select('''
        SELECT quantity_milli_units, movement_type
        FROM inventory_movements
        WHERE id = 'inventory-entry'
      ''').first;

      expect(movement['quantity_milli_units'], 1000);
      expect(movement['movement_type'], 'entry');

      // La migración fallida no debe haber instalado parcialmente
      // ninguno de los tres triggers nuevos.
      final triggers = rawDatabase.select('''
        SELECT name
        FROM sqlite_master
        WHERE type = 'trigger'
          AND name IN (
            'validate_inventory_balance_insert',
            'validate_inventory_balance_update',
            'prevent_inventory_balance_delete'
          )
      ''');

      expect(triggers, isEmpty);
    } finally {
      rawDatabase.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });
  test(
    'migra de version 21 a 23 y corrige restore_inventory_balance',
    () async {
      final (temporaryDirectory, databaseFile) =
          await createVersion20InventoryFixture(inconsistentBalance: false);

      // Simula una base v21 que todavía tiene la definición antigua
      // del trigger restore_inventory_balance.
      final rawDatabase = sqlite3.sqlite3.open(databaseFile.path);

      try {
        rawDatabase.execute('''
        DROP TRIGGER IF EXISTS restore_inventory_balance
      ''');

        rawDatabase.execute('''
        CREATE TRIGGER restore_inventory_balance
        AFTER UPDATE OF track_inventory ON products
        WHEN NEW.track_inventory = 1
        BEGIN
          INSERT OR IGNORE INTO inventory_balances (
            product_id,
            quantity_milli_units,
            updated_at
          )
          VALUES (
            NEW.id,
            0,
            CAST(strftime('%s', 'now') AS INTEGER) * 1000
          );
        END
      ''');

        rawDatabase.execute('PRAGMA user_version = 21');
      } finally {
        rawDatabase.close();
      }

      final database = AppDatabase.forTesting(NativeDatabase(databaseFile));

      try {
        // Ejecuta la migración v21 -> v22.
        await database.select(database.products).get();

        final version = await database
            .customSelect('PRAGMA user_version')
            .getSingle();

        expect(version.read<int>('user_version'), 23);

        final trigger = await database.customSelect('''
        SELECT sql
        FROM sqlite_master
        WHERE type = 'trigger'
          AND name = 'restore_inventory_balance'
      ''').getSingle();

        final triggerSql = trigger.read<String>('sql');

        expect(triggerSql, contains('OLD.track_inventory = 0'));
        expect(triggerSql, contains('NEW.track_inventory = 1'));

        // El saldo y el movimiento histórico deben conservarse.
        final balance = await database.customSelect('''
        SELECT quantity_milli_units
        FROM inventory_balances
        WHERE product_id = 'inventory-product'
      ''').getSingle();

        expect(balance.read<int>('quantity_milli_units'), 1000);

        final movementCount = await database.customSelect('''
        SELECT COUNT(*) AS total
        FROM inventory_movements
        WHERE product_id = 'inventory-product'
      ''').getSingle();

        expect(movementCount.read<int>('total'), 1);
      } finally {
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test('migra de version 22 a 23 y refuerza los importes de pagos', () async {
    final (temporaryDirectory, databaseFile) =
        await createVersion20InventoryFixture(inconsistentBalance: false);

    // Simula una base v22 con la definición histórica del trigger de pagos.
    final rawDatabase = sqlite3.sqlite3.open(databaseFile.path);

    try {
      rawDatabase.execute('''
        DROP TRIGGER IF EXISTS validate_sale_payment_insert
      ''');

      rawDatabase.execute('''
        CREATE TRIGGER validate_sale_payment_insert
        BEFORE INSERT ON sale_payments
        BEGIN
          SELECT RAISE(
            ABORT,
            'Solo se pueden registrar pagos en ventas confirmadas'
          )
          WHERE NOT EXISTS (
            SELECT 1
            FROM sales
            WHERE id = NEW.sale_id
              AND status = 'confirmed'
          );

          SELECT RAISE(
            ABORT,
            'El importe del pago debe ser mayor que cero'
          )
          WHERE NEW.amount_minor_units <= 0;

          SELECT RAISE(
            ABORT,
            'El importe aplicado debe ser mayor que cero'
          )
          WHERE NEW.applied_amount_minor_units <= 0;

          SELECT RAISE(
            ABORT,
            'El pago supera el saldo pendiente de la venta'
          )
          WHERE NEW.applied_amount_minor_units > (
            SELECT
              s.total_minor_units - COALESCE(
                (
                  SELECT SUM(sp.applied_amount_minor_units)
                  FROM sale_payments sp
                  WHERE sp.sale_id = s.id
                ),
                0
              )
            FROM sales s
            WHERE s.id = NEW.sale_id
          );
        END
      ''');

      // Comprueba que la base contiene realmente el trigger histórico de v22.
      final oldTrigger = rawDatabase.select('''
        SELECT sql
        FROM sqlite_master
        WHERE type = 'trigger'
          AND name = 'validate_sale_payment_insert'
      ''').single['sql'] as String;

      expect(
        oldTrigger,
        isNot(contains("typeof(NEW.amount_minor_units) <> 'integer'")),
      );
      expect(
        oldTrigger,
        isNot(contains(
          "typeof(NEW.applied_amount_minor_units) <> 'integer'",
        )),
      );
      expect(
        oldTrigger,
        contains('El pago supera el saldo pendiente de la venta'),
      );

      rawDatabase.execute('PRAGMA user_version = 22');
    } finally {
      rawDatabase.close();
    }

    final database = AppDatabase.forTesting(NativeDatabase(databaseFile));

    try {
      // Abrir la base ejecuta la migración v22 -> v23.
      await database.select(database.products).get();

      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();

      expect(version.read<int>('user_version'), 23);

      final trigger = await database.customSelect('''
        SELECT sql
        FROM sqlite_master
        WHERE type = 'trigger'
          AND name = 'validate_sale_payment_insert'
      ''').getSingle();

      final triggerSql = trigger.read<String>('sql');

      // La migración debe reemplazar la definición histórica por la de v23.
      expect(
        triggerSql,
        contains("typeof(NEW.amount_minor_units) <> 'integer'"),
      );
      expect(
        triggerSql,
        contains("typeof(NEW.applied_amount_minor_units) <> 'integer'"),
      );

      // Las validaciones de negocio que ya existían deben conservarse.
      expect(
        triggerSql,
        contains('Solo se pueden registrar pagos en ventas confirmadas'),
      );
      expect(
        triggerSql,
        contains('El importe del pago debe ser un entero mayor que cero'),
      );
      expect(
        triggerSql,
        contains('El importe aplicado debe ser un entero mayor que cero'),
      );
      expect(
        triggerSql,
        contains('El pago supera el saldo pendiente de la venta'),
      );
    } finally {
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });
}
