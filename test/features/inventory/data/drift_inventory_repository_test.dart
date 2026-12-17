import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart';
import 'package:gestion_comercial/features/inventory/data/drift_inventory_repository.dart';
import 'package:gestion_comercial/features/inventory/domain/enums/inventory_movement_type.dart';
import 'package:gestion_comercial/features/inventory/domain/errors/inventory_errors.dart';

void main() {
  late AppDatabase database;
  late DriftInventoryRepository repository;
  late String productId;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DriftInventoryRepository(database);
    productId = 'producto-001';

    await database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: productId,
            sku: 'PROD-001',
            name: 'Producto de prueba',
          ),
        );
  });

  tearDown(() async {
    await database.close();
  });

  test('El inventario comienza en cero', () async {
    expect(await repository.getStock(productId), 0);
  });

  test('Registra una entrada y actualiza las existencias', () async {
    final movementId = await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 100000,
      reason: 'Inventario inicial',
    );

    expect(movementId, isNotEmpty);
    expect(await repository.getStock(productId), 100000);
  });

  test('Calcula correctamente entradas y salidas', () async {
    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 100000,
      reason: 'Compra',
    );

    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.exit,
      quantityMilliUnits: 25000,
      reason: 'Venta',
    );

    expect(await repository.getStock(productId), 75000);
  });

  test('Registra devoluciones de clientes', () async {
    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.customerReturn,
      quantityMilliUnits: 5000,
      reason: 'Devolución de cliente',
    );

    expect(await repository.getStock(productId), 5000);
  });

  test('Rechaza cantidades iguales o inferiores a cero', () async {
    for (final quantity in [0, -1]) {
      await expectLater(
        repository.registerMovement(
          productId: productId,
          movementType: InventoryMovementType.entry,
          quantityMilliUnits: quantity,
          reason: 'Prueba',
        ),
        throwsA(isA<InvalidInventoryQuantity>()),
      );
    }

    expect(await repository.getStock(productId), 0);
  });

  test('Rechaza motivos vacíos o compuestos solo por espacios', () async {
    await expectLater(
      repository.registerMovement(
        productId: productId,
        movementType: InventoryMovementType.entry,
        quantityMilliUnits: 1000,
        reason: '   ',
      ),
      throwsA(isA<InvalidInventoryMovementReason>()),
    );

    expect(await repository.getStock(productId), 0);
  });

  test('Normaliza motivo y referencia', () async {
    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 1000,
      reason: '  Compra inicial  ',
      reference: '  REF-001  ',
    );

    final history = await repository.getMovementHistory(productId);

    expect(history.single.reason, 'Compra inicial');
    expect(history.single.reference, 'REF-001');
  });

  test('Convierte referencias vacías en null', () async {
    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 1000,
      reason: 'Compra',
      reference: '   ',
    );

    final history = await repository.getMovementHistory(productId);

    expect(history.single.reference, isNull);
  });

  test('Rechaza movimientos de productos inactivos', () async {
    await (database.update(database.products)
          ..where((table) => table.id.equals(productId)))
        .write(const ProductsCompanion(isActive: Value(false)));

    await expectLater(
      repository.registerMovement(
        productId: productId,
        movementType: InventoryMovementType.entry,
        quantityMilliUnits: 1000,
        reason: 'Prueba',
      ),
      throwsA(isA<InventoryProductUnavailable>()),
    );

    expect(await repository.getStock(productId), 0);
  });

  test('Rechaza movimientos si el producto no controla inventario', () async {
    await (database.update(database.products)
          ..where((table) => table.id.equals(productId)))
        .write(const ProductsCompanion(trackInventory: Value(false)));

    await expectLater(
      repository.registerMovement(
        productId: productId,
        movementType: InventoryMovementType.entry,
        quantityMilliUnits: 1000,
        reason: 'Prueba',
      ),
      throwsA(isA<InventoryTrackingNotEnabled>()),
    );
  });

  test('Rechaza salidas superiores a las existencias', () async {
    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Compra',
    );

    await expectLater(
      repository.registerMovement(
        productId: productId,
        movementType: InventoryMovementType.exit,
        quantityMilliUnits: 15000,
        reason: 'Venta',
      ),
      throwsA(isA<InsufficientInventoryStock>()),
    );

    expect(await repository.getStock(productId), 10000);
  });

  test('El historial devuelve movimientos del dominio', () async {
    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Compra',
    );

    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.exit,
      quantityMilliUnits: 2000,
      reason: 'Venta',
    );

    final history = await repository.getMovementHistory(productId);

    expect(history, hasLength(2));
    expect(
      history.map((movement) => movement.movementType),
      containsAll([InventoryMovementType.entry, InventoryMovementType.exit]),
    );
  });

  test('watchInventory incluye productos activos con saldo cero', () async {
    final expectation = expectLater(
      repository.watchInventory(),
      emits(
        isA<List>().having(
          (items) => items.single.quantityMilliUnits,
          'saldo inicial',
          0,
        ),
      ),
    );

    await expectation;
  });

  test(
    'watchInventory excluye productos inactivos y sin seguimiento',
    () async {
      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'producto-002',
              sku: 'PROD-002',
              name: 'Producto inactivo',
              isActive: const Value(false),
            ),
          );

      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'producto-003',
              sku: 'PROD-003',
              name: 'Producto sin seguimiento',
              trackInventory: const Value(false),
            ),
          );

      final inventory = await repository.watchInventory().first;

      expect(inventory, hasLength(1));
      expect(inventory.single.product.id, productId);
    },
  );

  test('watchInventory actualiza las existencias', () async {
    final expectation = expectLater(
      repository.watchInventory(),
      emitsInOrder([
        isA<List>().having(
          (items) => items.single.quantityMilliUnits,
          'saldo inicial',
          0,
        ),
        isA<List>().having(
          (items) => items.single.quantityMilliUnits,
          'saldo actualizado',
          2500,
        ),
      ]),
    );

    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 2500,
      reason: 'Entrada de prueba',
    );

    await expectation;
  });

  test(
    'watchRecentMovements devuelve movimiento y producto asociados',
    () async {
      await repository.registerMovement(
        productId: productId,
        movementType: InventoryMovementType.entry,
        quantityMilliUnits: 5000,
        reason: 'Compra inicial',
      );

      final movements = await repository.watchRecentMovements().first;

      expect(movements, hasLength(1));
      expect(movements.single.product.id, productId);
      expect(movements.single.product.name, 'Producto de prueba');
      expect(
        movements.single.movement.movementType,
        InventoryMovementType.entry,
      );
      expect(movements.single.movement.reason, 'Compra inicial');
    },
  );

  test('watchRecentMovements respeta el límite solicitado', () async {
    for (var i = 0; i < 3; i++) {
      await repository.registerMovement(
        productId: productId,
        movementType: InventoryMovementType.entry,
        quantityMilliUnits: 1000,
        reason: 'Entrada $i',
      );
    }

    final movements = await repository.watchRecentMovements(limit: 2).first;

    expect(movements, hasLength(2));
  });

  test('watchStock emite los cambios del inventario', () async {
    final expectation = expectLater(
      repository.watchStock(productId),
      emitsInOrder([0, 10000, 7000]),
    );

    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Inventario inicial',
    );

    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.exit,
      quantityMilliUnits: 3000,
      reason: 'Salida',
    );

    await expectation;
  });

  test('Corrige una entrada mediante una salida compensatoria', () async {
    final originalId = await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Compra inicial',
    );

    final correctionId = await repository.correctMovement(
      originalMovementId: originalId,
      reason: 'Error en el registro',
    );

    expect(await repository.getStock(productId), 0);

    final history = await repository.getMovementHistory(productId);
    final correction = history.firstWhere(
      (movement) => movement.id == correctionId,
    );

    expect(history, hasLength(2));
    expect(correction.movementType, InventoryMovementType.exit);
    expect(correction.quantityMilliUnits, 10000);
    expect(correction.correctionOfId, originalId);
  });

  test('Corregir una salida restaura las existencias', () async {
    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Inventario inicial',
    );

    final originalId = await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.exit,
      quantityMilliUnits: 4000,
      reason: 'Venta',
    );

    expect(await repository.getStock(productId), 6000);

    await repository.correctMovement(
      originalMovementId: originalId,
      reason: 'Anulación de venta',
    );

    expect(await repository.getStock(productId), 10000);
  });

  test('Impide corregir dos veces el mismo movimiento', () async {
    final originalId = await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Compra',
    );

    await repository.correctMovement(
      originalMovementId: originalId,
      reason: 'Primera corrección',
    );

    await expectLater(
      repository.correctMovement(
        originalMovementId: originalId,
        reason: 'Segunda corrección',
      ),
      throwsA(isA<InventoryMovementAlreadyCorrected>()),
    );

    expect(await repository.getStock(productId), 0);
  });

  test('Impide corregir un movimiento compensatorio', () async {
    final originalId = await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Compra',
    );

    final correctionId = await repository.correctMovement(
      originalMovementId: originalId,
      reason: 'Corrección',
    );

    await expectLater(
      repository.correctMovement(
        originalMovementId: correctionId,
        reason: 'Intento de segunda corrección',
      ),
      throwsA(isA<InventoryCorrectionNotAllowed>()),
    );

    expect(await repository.getStock(productId), 0);
  });

  test('Rechaza una corrección que dejaría el stock negativo', () async {
    final originalId = await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Compra',
    );

    await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.exit,
      quantityMilliUnits: 8000,
      reason: 'Venta',
    );

    await expectLater(
      repository.correctMovement(
        originalMovementId: originalId,
        reason: 'Anulación de compra',
      ),
      throwsA(isA<InsufficientStockForInventoryCorrection>()),
    );

    expect(await repository.getStock(productId), 2000);
  });

  test('Rechaza corregir un movimiento inexistente', () async {
    await expectLater(
      repository.correctMovement(
        originalMovementId: 'movimiento-inexistente',
        reason: 'Corrección',
      ),
      throwsA(isA<InventoryMovementNotFound>()),
    );
  });

  test('correctMovementInTransaction respeta la transacción externa', () async {
    final originalId = await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Compra',
    );

    await expectLater(
      database.transaction(() async {
        await repository.correctMovementInTransaction(
          originalMovementId: originalId,
          reason: 'Corrección dentro de transacción',
        );

        throw StateError('Forzar rollback externo');
      }),
      throwsA(isA<StateError>()),
    );

    expect(await repository.getStock(productId), 10000);

    final history = await repository.getMovementHistory(productId);
    expect(history, hasLength(1));
    expect(history.single.id, originalId);
  });

  test('Permite corregir movimientos de productos inactivos', () async {
    final originalId = await repository.registerMovement(
      productId: productId,
      movementType: InventoryMovementType.entry,
      quantityMilliUnits: 10000,
      reason: 'Compra',
    );

    await (database.update(database.products)
          ..where((table) => table.id.equals(productId)))
        .write(const ProductsCompanion(isActive: Value(false)));

    await repository.correctMovement(
      originalMovementId: originalId,
      reason: 'Corrección histórica',
    );

    expect(await repository.getStock(productId), 0);
  });
}
