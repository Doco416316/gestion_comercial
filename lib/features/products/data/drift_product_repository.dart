import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../domain/entities/product.dart' as domain_product;
import '../domain/entities/product_price.dart' as domain_price;
import '../domain/errors/product_errors.dart';
import '../domain/repositories/product_repository.dart' as domain_repository;
import '../domain/value_objects/product_draft.dart';
import 'mappers/product_mapper.dart';

/// Adaptador que implementa el repositorio de dominio mediante Drift.
final class DriftProductRepository
    implements domain_repository.ProductRepository {
  DriftProductRepository(this._database);

  final db.AppDatabase _database;

  static const Uuid _uuid = Uuid();

  String _normalizeSku(String sku) => sku.trim().toUpperCase();

  @override
  Future<String> createProduct(ProductDraft draft) async {
    try {
      return await _database.transaction(() async {
        await _ensureSkuAvailable(draft.sku);

        final id = _uuid.v4();

        await _database
            .into(_database.products)
            .insert(ProductMapper.toInsertCompanion(id: id, draft: draft));

        return id;
      });
    } catch (error) {
      if (_isSkuUniqueViolation(error)) {
        throw const DuplicateProductSku();
      }
      rethrow;
    }
  }

  @override
  Future<void> updateProduct({
    required String id,
    required ProductDraft draft,
  }) async {
    try {
      await _database.transaction(() async {
        final existing = await _findDataById(id);

        if (existing == null) {
          throw const ProductNotFound();
        }

        final inventoryConfigurationChanged =
            existing.unit != draft.unit ||
            existing.trackInventory != draft.trackInventory;

        if (inventoryConfigurationChanged && await _hasInventoryActivity(id)) {
          throw const ProductInventoryConfigurationLocked();
        }

        await _ensureSkuAvailable(draft.sku, excludingId: id);

        await (_database.update(
          _database.products,
        )..where((table) => table.id.equals(id))).write(
          ProductMapper.toUpdateCompanion(
            draft: draft,
            updatedAt: DateTime.now(),
          ),
        );
      });
    } catch (error) {
      if (_isSkuUniqueViolation(error)) {
        throw const DuplicateProductSku();
      }
      rethrow;
    }
  }

  @override
  Stream<List<domain_product.Product>> watchActiveProducts() {
    return watchAll();
  }

  @override
  Stream<List<domain_product.Product>> watchAll({
    bool includeInactive = false,
  }) {
    final statement = _database.select(_database.products);

    if (!includeInactive) {
      statement.where((table) => table.isActive.equals(true));
    }

    statement.orderBy([(table) => OrderingTerm.asc(table.name)]);

    return statement.watch().map(
      (rows) => rows.map(ProductMapper.fromDrift).toList(growable: false),
    );
  }

  @override
  Future<domain_product.Product?> findById(String id) async {
    final data = await _findDataById(id);

    return data == null ? null : ProductMapper.fromDrift(data);
  }

  @override
  Future<domain_product.Product?> findBySku(String sku) async {
    final normalizedSku = _normalizeSku(sku);

    final data = await (_database.select(
      _database.products,
    )..where((table) => table.sku.equals(normalizedSku))).getSingleOrNull();

    return data == null ? null : ProductMapper.fromDrift(data);
  }

  @override
  Future<void> setPrice({
    required String productId,
    required String currencyCode,
    required int amountMinorUnits,
  }) {
    if (amountMinorUnits < 0) {
      throw const InvalidProductPrice();
    }

    final normalizedCurrencyCode = currencyCode.trim().toUpperCase();

    return _database.transaction(() async {
      final product = await _findDataById(productId);

      if (product == null || !product.isActive) {
        throw const ProductUnavailable();
      }

      final currency =
          await (_database.select(_database.currencies)
                ..where((table) => table.code.equals(normalizedCurrencyCode)))
              .getSingleOrNull();

      if (currency == null || !currency.isActive) {
        throw const ProductCurrencyUnavailable();
      }

      await _database
          .into(_database.productPrices)
          .insertOnConflictUpdate(
            ProductMapper.toPriceCompanion(
              productId: productId,
              currencyCode: normalizedCurrencyCode,
              amountMinorUnits: amountMinorUnits,
              updatedAt: DateTime.now(),
            ),
          );
    });
  }

  @override
  Future<domain_price.ProductPrice?> findPrice({
    required String productId,
    required String currencyCode,
  }) async {
    final normalizedCurrencyCode = currencyCode.trim().toUpperCase();

    final data =
        await (_database.select(_database.productPrices)..where(
              (table) =>
                  table.productId.equals(productId) &
                  table.currencyCode.equals(normalizedCurrencyCode),
            ))
            .getSingleOrNull();

    return data == null ? null : ProductMapper.priceFromDrift(data);
  }

  @override
  Stream<List<domain_price.ProductPrice>> watchPrices(String productId) {
    final statement = _database.select(_database.productPrices)
      ..where((table) => table.productId.equals(productId))
      ..orderBy([(table) => OrderingTerm.asc(table.currencyCode)]);

    return statement.watch().map(
      (rows) => rows.map(ProductMapper.priceFromDrift).toList(growable: false),
    );
  }

  @override
  Future<void> setActive(String productId, bool active) {
    return _database.transaction(() async {
      final existing = await _findDataById(productId);

      if (existing == null) {
        throw const ProductNotFound();
      }

      if (existing.isActive == active) {
        return;
      }

      await (_database.update(
        _database.products,
      )..where((table) => table.id.equals(productId))).write(
        db.ProductsCompanion(
          isActive: Value(active),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<db.Product?> _findDataById(String id) {
    return (_database.select(
      _database.products,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
  }

  Future<void> _ensureSkuAvailable(String sku, {String? excludingId}) async {
    final normalizedSku = _normalizeSku(sku);

    final statement = _database.select(_database.products)
      ..where((table) => table.sku.equals(normalizedSku));

    if (excludingId != null) {
      statement.where((table) => table.id.isNotValue(excludingId));
    }

    final existing = await statement.getSingleOrNull();

    if (existing != null) {
      throw const DuplicateProductSku();
    }
  }

  Future<bool> _hasInventoryActivity(String productId) async {
    final movement =
        await (_database.select(_database.inventoryMovements)
              ..where((table) => table.productId.equals(productId))
              ..limit(1))
            .getSingleOrNull();

    if (movement != null) {
      return true;
    }

    final balance = await (_database.select(
      _database.inventoryBalances,
    )..where((table) => table.productId.equals(productId))).getSingleOrNull();

    return balance != null && balance.quantityMilliUnits != 0;
  }

  bool _isSkuUniqueViolation(Object error) {
    return error.toString().contains('UNIQUE constraint failed: products.sku');
  }
}
