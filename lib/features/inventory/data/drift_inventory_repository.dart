import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart' as db;
import '../domain/entities/inventory_movement.dart' as domain_movement;
import '../domain/entities/inventory_movement_entry.dart' as domain_entry;
import '../domain/entities/inventory_stock.dart' as domain_stock;
import '../domain/enums/inventory_movement_type.dart';
import '../domain/errors/inventory_errors.dart';
import '../domain/repositories/inventory_movement_correction.dart';
import '../domain/repositories/inventory_repository.dart' as domain_repository;
import 'mappers/inventory_mapper.dart';

/// Implementación Drift de los contratos de inventario.
final class DriftInventoryRepository
    implements
        domain_repository.InventoryRepository,
        InventoryMovementCorrection {
  DriftInventoryRepository(this._database);

  final db.AppDatabase _database;
  static const _uuid = Uuid();

  static const _movementTypes = {
    'entry',
    'exit',
    'positive_adjustment',
    'negative_adjustment',
    'customer_return',
    'supplier_return',
  };

  String _normalizeText(String value) => value.trim();

  String? _normalizeOptionalText(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  @override
  Stream<List<domain_stock.InventoryStock>> watchInventory() {
    final query = _database.customSelect(
      '''
      SELECT products.*,
        COALESCE(
          inventory_balances.quantity_milli_units,
          0
        ) AS current_quantity_milli_units
      FROM products
      LEFT JOIN inventory_balances
        ON inventory_balances.product_id = products.id
      WHERE products.track_inventory = 1
        AND products.is_active = 1
      ORDER BY products.name ASC
      ''',
      readsFrom: {
        _database.products,
        _database.inventoryBalances,
        _database.inventoryMovements,
      },
    );

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => InventoryMapper.stockFromDrift(
              product: _database.products.map(row.data),
              quantityMilliUnits: row.read<int>('current_quantity_milli_units'),
            ),
          )
          .toList(),
    );
  }

  @override
  Stream<List<domain_entry.InventoryMovementEntry>> watchRecentMovements({
    int limit = 100,
  }) {
    final query =
        _database.select(_database.inventoryMovements).join([
            innerJoin(
              _database.products,
              _database.products.id.equalsExp(
                _database.inventoryMovements.productId,
              ),
            ),
          ])
          ..orderBy([
            OrderingTerm(
              expression: _database.inventoryMovements.createdAt,
              mode: OrderingMode.desc,
            ),
            OrderingTerm(
              expression: _database.inventoryMovements.id,
              mode: OrderingMode.desc,
            ),
          ])
          ..limit(limit);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => InventoryMapper.movementEntryFromDrift(
              movement: row.readTable(_database.inventoryMovements),
              product: row.readTable(_database.products),
            ),
          )
          .toList(),
    );
  }

  @override
  Future<int> getStock(String productId) async {
    final balance = await (_database.select(
      _database.inventoryBalances,
    )..where((table) => table.productId.equals(productId))).getSingleOrNull();

    return balance?.quantityMilliUnits ?? 0;
  }

  @override
  Stream<int> watchStock(String productId) {
    return _database
        .customSelect(
          '''
          SELECT quantity_milli_units
          FROM inventory_balances
          WHERE product_id = ?
          ''',
          variables: [Variable<String>(productId)],
          readsFrom: {
            _database.inventoryBalances,
            _database.inventoryMovements,
          },
        )
        .watch()
        .map(
          (rows) =>
              rows.isEmpty ? 0 : rows.first.read<int>('quantity_milli_units'),
        );
  }

  @override
  Future<String> registerMovement({
    required String productId,
    required InventoryMovementType movementType,
    required int quantityMilliUnits,
    required String reason,
    String? reference,
  }) async {
    final normalizedReason = _normalizeText(reason);
    final normalizedReference = _normalizeOptionalText(reference);

    if (!_movementTypes.contains(movementType.databaseValue)) {
      throw const InvalidInventoryMovementType();
    }

    if (quantityMilliUnits <= 0) {
      throw const InvalidInventoryQuantity();
    }

    if (normalizedReason.isEmpty) {
      throw const InvalidInventoryMovementReason();
    }

    final movementId = _uuid.v4();

    await _database.transaction(() async {
      final product = await (_database.select(
        _database.products,
      )..where((table) => table.id.equals(productId))).getSingleOrNull();

      if (product == null || !product.isActive) {
        throw const InventoryProductUnavailable();
      }

      if (!product.trackInventory) {
        throw const InventoryTrackingNotEnabled();
      }

      if (!movementType.increasesStock) {
        final currentStock = await getStock(productId);

        if (currentStock < quantityMilliUnits) {
          throw const InsufficientInventoryStock();
        }
      }

      await _database
          .into(_database.inventoryMovements)
          .insert(
            db.InventoryMovementsCompanion.insert(
              id: movementId,
              productId: productId,
              movementType: movementType.databaseValue,
              quantityMilliUnits: quantityMilliUnits,
              reason: normalizedReason,
              reference: Value(normalizedReference),
            ),
          );
    });

    return movementId;
  }

  @override
  Future<String> correctMovement({
    required String originalMovementId,
    required String reason,
    String? reference,
  }) {
    return _database.transaction(
      () => correctMovementInTransaction(
        originalMovementId: originalMovementId,
        reason: reason,
        reference: reference,
      ),
    );
  }

  @override
  Future<String> correctMovementInTransaction({
    required String originalMovementId,
    required String reason,
    String? reference,
  }) async {
    final normalizedReason = _normalizeText(reason);
    final normalizedReference = _normalizeOptionalText(reference);

    if (normalizedReason.isEmpty) {
      throw const InvalidInventoryMovementReason();
    }

    final original = await (_database.select(
      _database.inventoryMovements,
    )..where((table) => table.id.equals(originalMovementId))).getSingleOrNull();

    if (original == null) {
      throw const InventoryMovementNotFound();
    }

    if (original.correctionOfId != null) {
      throw const InventoryCorrectionNotAllowed();
    }

    final existingCorrection =
        await (_database.select(_database.inventoryMovements)..where(
              (table) => table.correctionOfId.equals(originalMovementId),
            ))
            .getSingleOrNull();

    if (existingCorrection != null) {
      throw const InventoryMovementAlreadyCorrected();
    }

    final originalType = InventoryMovementType.fromDatabaseValue(
      original.movementType,
    );

    if (originalType == null) {
      throw const InvalidInventoryMovementType();
    }

    final inverseType = originalType.inverse;

    if (!_movementTypes.contains(inverseType.databaseValue)) {
      throw const InventoryMovementTypeNotCorrectable();
    }

    if (!inverseType.increasesStock) {
      final currentStock = await getStock(original.productId);

      if (currentStock < original.quantityMilliUnits) {
        throw const InsufficientStockForInventoryCorrection();
      }
    }

    final correctionId = _uuid.v4();

    await _database
        .into(_database.inventoryMovements)
        .insert(
          db.InventoryMovementsCompanion.insert(
            id: correctionId,
            productId: original.productId,
            movementType: inverseType.databaseValue,
            quantityMilliUnits: original.quantityMilliUnits,
            reason: normalizedReason,
            reference: Value(normalizedReference),
            correctionOfId: Value(originalMovementId),
          ),
        );

    return correctionId;
  }

  @override
  Future<List<domain_movement.InventoryMovement>> getMovementHistory(
    String productId,
  ) async {
    final query = _database.select(_database.inventoryMovements)
      ..where((table) => table.productId.equals(productId))
      ..orderBy([
        (table) =>
            OrderingTerm(expression: table.createdAt, mode: OrderingMode.desc),
        (table) => OrderingTerm(expression: table.id, mode: OrderingMode.desc),
      ]);

    final movements = await query.get();

    return movements.map(InventoryMapper.movementFromDrift).toList();
  }
}
