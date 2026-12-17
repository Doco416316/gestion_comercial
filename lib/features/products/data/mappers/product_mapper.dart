import 'package:drift/drift.dart' as drift;

import '../../../../core/database/app_database.dart' as db;
import '../../domain/entities/product.dart' as domain_product;
import '../../domain/entities/product_price.dart' as domain_price;
import '../../domain/value_objects/product_draft.dart';

/// Convierte entre los modelos generados por Drift y el dominio.
abstract final class ProductMapper {
  static domain_product.Product fromDrift(db.Product data) {
    return domain_product.Product(
      id: data.id,
      sku: data.sku,
      name: data.name,
      description: data.description,
      category: data.category,
      unit: data.unit,
      trackInventory: data.trackInventory,
      isActive: data.isActive,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
    );
  }

  static domain_price.ProductPrice priceFromDrift(db.ProductPrice data) {
    return domain_price.ProductPrice(
      productId: data.productId,
      currencyCode: data.currencyCode,
      amountMinorUnits: data.amountMinorUnits,
      updatedAt: data.updatedAt,
    );
  }

  static db.ProductsCompanion toInsertCompanion({
    required String id,
    required ProductDraft draft,
  }) {
    return db.ProductsCompanion.insert(
      id: id,
      sku: draft.sku,
      name: draft.name,
      description: drift.Value(draft.description),
      category: drift.Value(draft.category),
      unit: drift.Value(draft.unit),
      trackInventory: drift.Value(draft.trackInventory),
    );
  }

  static db.ProductsCompanion toUpdateCompanion({
    required ProductDraft draft,
    required DateTime updatedAt,
  }) {
    return db.ProductsCompanion(
      sku: drift.Value(draft.sku),
      name: drift.Value(draft.name),
      description: drift.Value(draft.description),
      category: drift.Value(draft.category),
      unit: drift.Value(draft.unit),
      trackInventory: drift.Value(draft.trackInventory),
      updatedAt: drift.Value(updatedAt),
    );
  }

  static db.ProductPricesCompanion toPriceCompanion({
    required String productId,
    required String currencyCode,
    required int amountMinorUnits,
    required DateTime updatedAt,
  }) {
    return db.ProductPricesCompanion.insert(
      productId: productId,
      currencyCode: currencyCode,
      amountMinorUnits: amountMinorUnits,
      updatedAt: drift.Value(updatedAt),
    );
  }
}
