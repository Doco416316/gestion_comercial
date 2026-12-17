import '../entities/product.dart';
import '../entities/product_price.dart';
import '../value_objects/product_draft.dart';

abstract interface class ProductRepository {
  Future<String> createProduct(ProductDraft draft);

  Future<void> updateProduct({required String id, required ProductDraft draft});

  Stream<List<Product>> watchActiveProducts();

  Stream<List<Product>> watchAll({bool includeInactive = false});

  Future<Product?> findById(String id);

  Future<Product?> findBySku(String sku);

  Future<void> setPrice({
    required String productId,
    required String currencyCode,
    required int amountMinorUnits,
  });

  Future<ProductPrice?> findPrice({
    required String productId,
    required String currencyCode,
  });

  Stream<List<ProductPrice>> watchPrices(String productId);

  Future<void> setActive(String productId, bool active);
}
