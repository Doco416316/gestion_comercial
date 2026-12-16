
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/products/application/queries/get_product_by_id.dart';
import 'package:gestion_comercial/features/products/application/queries/get_product_by_sku.dart';
import 'package:gestion_comercial/features/products/application/queries/get_product_price.dart';
import 'package:gestion_comercial/features/products/application/queries/watch_product_prices.dart';
import 'package:gestion_comercial/features/products/application/queries/watch_products.dart';
import 'package:gestion_comercial/features/products/application/use_cases/create_product.dart';
import 'package:gestion_comercial/features/products/application/use_cases/set_product_active.dart';
import 'package:gestion_comercial/features/products/application/use_cases/set_product_price.dart';
import 'package:gestion_comercial/features/products/application/use_cases/update_product.dart';
import 'package:gestion_comercial/features/products/domain/entities/product.dart';
import 'package:gestion_comercial/features/products/domain/entities/product_price.dart';
import 'package:gestion_comercial/features/products/domain/errors/product_errors.dart';
import 'package:gestion_comercial/features/products/domain/repositories/product_repository.dart';
import 'package:gestion_comercial/features/products/domain/value_objects/product_draft.dart';

void main() {
  late FakeProductRepository repository;

  final product = Product(
    id: 'product-1',
    sku: 'SKU-001',
    name: 'Producto de prueba',
    description: 'Descripción',
    category: 'General',
    unit: 'unidad',
    trackInventory: true,
    isActive: true,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 2),
  );

  final inactiveProduct = Product(
    id: 'product-2',
    sku: 'SKU-002',
    name: 'Producto inactivo',
    description: null,
    category: null,
    unit: 'unidad',
    trackInventory: true,
    isActive: false,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 2),
  );

  final price = ProductPrice(
    productId: 'product-1',
    currencyCode: 'USD',
    amountMinorUnits: 1250,
    updatedAt: DateTime(2026, 1, 2),
  );

  ProductDraft createDraft() {
    return ProductDraft(
      sku: 'sku-001',
      name: 'Producto de prueba',
    );
  }

  setUp(() {
    repository = FakeProductRepository(
      products: [product, inactiveProduct],
      prices: [price],
    );
  });

  group('CreateProduct', () {
    test('delega la creación y devuelve el identificador', () async {
      final draft = createDraft();
      final useCase = CreateProduct(repository);

      final result = await useCase.call(draft);

      expect(result, 'new-product-id');
      expect(repository.createdDraft, same(draft));
    });
  });

  group('UpdateProduct', () {
    test('delega la actualización con el ID y borrador recibidos', () async {
      final draft = createDraft();
      final useCase = UpdateProduct(repository);

      await useCase.call(
        id: 'product-1',
        draft: draft,
      );

      expect(repository.updatedProductId, 'product-1');
      expect(repository.updatedDraft, same(draft));
    });
  });

  group('SetProductActive', () {
    test('delega la activación del producto', () async {
      final useCase = SetProductActive(repository);

      await useCase.call(
        productId: 'product-1',
        active: true,
      );

      expect(repository.activeProductId, 'product-1');
      expect(repository.activeValue, isTrue);
    });

    test('delega la desactivación del producto', () async {
      final useCase = SetProductActive(repository);

      await useCase.call(
        productId: 'product-1',
        active: false,
      );

      expect(repository.activeProductId, 'product-1');
      expect(repository.activeValue, isFalse);
    });
  });

  group('SetProductPrice', () {
    test('normaliza la moneda y delega el precio', () async {
      final useCase = SetProductPrice(repository);

      await useCase.call(
        productId: 'product-1',
        currencyCode: ' usd ',
        amountMinorUnits: 1250,
      );

      expect(repository.pricedProductId, 'product-1');
      expect(repository.pricedCurrencyCode, 'USD');
      expect(repository.pricedAmountMinorUnits, 1250);
    });

    test('rechaza importes negativos', () {
      final useCase = SetProductPrice(repository);

      expect(
        () => useCase.call(
          productId: 'product-1',
          currencyCode: 'USD',
          amountMinorUnits: -1,
        ),
        throwsA(isA<InvalidProductPrice>()),
      );

      expect(repository.pricedProductId, isNull);
    });

    test('permite un precio igual a cero', () async {
      final useCase = SetProductPrice(repository);

      await useCase.call(
        productId: 'product-1',
        currencyCode: 'CUP',
        amountMinorUnits: 0,
      );

      expect(repository.pricedAmountMinorUnits, 0);
    });
  });

  group('GetProductById', () {
    test('devuelve el producto encontrado', () async {
      final useCase = GetProductById(repository);

      final result = await useCase.call('product-1');

      expect(result, same(product));
      expect(repository.searchedProductId, 'product-1');
    });

    test('devuelve null cuando el producto no existe', () async {
      final useCase = GetProductById(repository);

      final result = await useCase.call('missing');

      expect(result, isNull);
    });
  });

  group('GetProductBySku', () {
    test('delega la búsqueda por SKU', () async {
      final useCase = GetProductBySku(repository);

      final result = await useCase.call('SKU-001');

      expect(result, same(product));
      expect(repository.searchedSku, 'SKU-001');
    });
  });

  group('WatchProducts', () {
    test('observa los productos activos por defecto', () async {
      final useCase = WatchProducts(repository);

      final result = await useCase.call().first;

      expect(result, [product]);
      expect(repository.includeInactive, isFalse);
    });

    test('incluye productos inactivos cuando se solicita', () async {
      final useCase = WatchProducts(repository);

      final result = await useCase
          .call(includeInactive: true)
          .first;

      expect(result, [product, inactiveProduct]);
      expect(repository.includeInactive, isTrue);
    });
  });

  group('GetProductPrice', () {
    test('normaliza la moneda y devuelve el precio encontrado', () async {
      final useCase = GetProductPrice(repository);

      final result = await useCase.call(
        productId: 'product-1',
        currencyCode: ' usd ',
      );

      expect(result, same(price));
      expect(repository.searchedPriceProductId, 'product-1');
      expect(repository.searchedPriceCurrencyCode, 'USD');
    });

    test('devuelve null cuando no existe el precio', () async {
      final useCase = GetProductPrice(repository);

      final result = await useCase.call(
        productId: 'product-1',
        currencyCode: 'EUR',
      );

      expect(result, isNull);
    });
  });

  group('WatchProductPrices', () {
    test('observa los precios del producto solicitado', () async {
      final useCase = WatchProductPrices(repository);

      final result = await useCase.call('product-1').first;

      expect(result, [price]);
      expect(repository.watchedPricesProductId, 'product-1');
    });
  });
}

class FakeProductRepository implements ProductRepository {
  FakeProductRepository({
    required this.products,
    required this.prices,
  });

  final List<Product> products;
  final List<ProductPrice> prices;

  ProductDraft? createdDraft;
  String? updatedProductId;
  ProductDraft? updatedDraft;

  String? activeProductId;
  bool? activeValue;

  String? pricedProductId;
  String? pricedCurrencyCode;
  int? pricedAmountMinorUnits;

  String? searchedProductId;
  String? searchedSku;

  bool? includeInactive;

  String? searchedPriceProductId;
  String? searchedPriceCurrencyCode;

  String? watchedPricesProductId;

  @override
  Future<String> createProduct(ProductDraft draft) async {
    createdDraft = draft;
    return 'new-product-id';
  }

  @override
  Future<void> updateProduct({
    required String id,
    required ProductDraft draft,
  }) async {
    updatedProductId = id;
    updatedDraft = draft;
  }

  @override
  Stream<List<Product>> watchActiveProducts() {
    return Stream.value(
      products.where((product) => product.isActive).toList(),
    );
  }

  @override
  Stream<List<Product>> watchAll({
    bool includeInactive = false,
  }) {
    this.includeInactive = includeInactive;

    final result = includeInactive
        ? products
        : products.where((product) => product.isActive).toList();

    return Stream.value(result);
  }

  @override
  Future<Product?> findById(String id) async {
    searchedProductId = id;

    for (final product in products) {
      if (product.id == id) return product;
    }

    return null;
  }

  @override
  Future<Product?> findBySku(String sku) async {
    searchedSku = sku;

    for (final product in products) {
      if (product.sku == sku) return product;
    }

    return null;
  }

  @override
  Future<void> setPrice({
    required String productId,
    required String currencyCode,
    required int amountMinorUnits,
  }) async {
    pricedProductId = productId;
    pricedCurrencyCode = currencyCode;
    pricedAmountMinorUnits = amountMinorUnits;
  }

  @override
  Future<ProductPrice?> findPrice({
    required String productId,
    required String currencyCode,
  }) async {
    searchedPriceProductId = productId;
    searchedPriceCurrencyCode = currencyCode;

    for (final price in prices) {
      if (price.productId == productId &&
          price.currencyCode == currencyCode) {
        return price;
      }
    }

    return null;
  }

  @override
  Stream<List<ProductPrice>> watchPrices(String productId) {
    watchedPricesProductId = productId;

    return Stream.value(
      prices.where((price) => price.productId == productId).toList(),
    );
  }

  @override
  Future<void> setActive(String productId, bool active) async {
    activeProductId = productId;
    activeValue = active;
  }
}
