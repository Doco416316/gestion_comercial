import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart' as db;
import '../../../../core/providers/database_provider.dart';
import '../../application/use_cases/create_product.dart';
import '../../application/use_cases/set_product_active.dart';
import '../../application/use_cases/update_product.dart';
import '../../data/drift_product_repository.dart';
import '../../data/product_repository.dart';
import '../../domain/entities/product.dart' as domain_product;
import '../../domain/repositories/product_repository.dart' as domain_repository;

// Providers legacy: se conservan para Dashboard, Inventory y otros consumidores.
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(ref.watch(appDatabaseProvider));
});

final productsStreamProvider = StreamProvider.family<List<db.Product>, bool>((
  ref,
  includeInactive,
) {
  return ref
      .watch(productRepositoryProvider)
      .watchAll(includeInactive: includeInactive);
});

// Repositorio de dominio implementado mediante Drift.
final domainProductRepositoryProvider =
    Provider<domain_repository.ProductRepository>((ref) {
      return DriftProductRepository(ref.watch(appDatabaseProvider));
    });

// Casos de uso.
final createProductProvider = Provider<CreateProduct>((ref) {
  return CreateProduct(ref.watch(domainProductRepositoryProvider));
});

final updateProductProvider = Provider<UpdateProduct>((ref) {
  return UpdateProduct(ref.watch(domainProductRepositoryProvider));
});

final setProductActiveProvider = Provider<SetProductActive>((ref) {
  return SetProductActive(ref.watch(domainProductRepositoryProvider));
});

// Flujo de productos mediante entidades independientes de Drift.
final domainProductsStreamProvider =
    StreamProvider.family<List<domain_product.Product>, bool>((
      ref,
      includeInactive,
    ) {
      return ref
          .watch(domainProductRepositoryProvider)
          .watchAll(includeInactive: includeInactive);
    });
