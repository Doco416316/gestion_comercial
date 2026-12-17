import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/inventory/application/queries/get_inventory_movement_history.dart';
import 'package:gestion_comercial/features/inventory/application/queries/get_inventory_stock.dart';
import 'package:gestion_comercial/features/inventory/application/queries/watch_inventory.dart';
import 'package:gestion_comercial/features/inventory/application/queries/watch_inventory_stock.dart';
import 'package:gestion_comercial/features/inventory/application/queries/watch_recent_inventory_movements.dart';
import 'package:gestion_comercial/features/inventory/domain/entities/inventory_movement.dart';
import 'package:gestion_comercial/features/inventory/domain/entities/inventory_movement_entry.dart';
import 'package:gestion_comercial/features/inventory/domain/entities/inventory_stock.dart';
import 'package:gestion_comercial/features/inventory/domain/repositories/inventory_repository.dart';

void main() {
  late _FakeInventoryRepository repository;

  setUp(() {
    repository = _FakeInventoryRepository();
  });

  group('Inventory application queries', () {
    test('WatchInventory delegates to the repository', () async {
      final result = await WatchInventory(repository)().first;

      expect(result, isEmpty);
      expect(repository.watchInventoryCalled, isTrue);
    });

    test(
      'WatchRecentInventoryMovements forwards the requested limit',
      () async {
        final result = await WatchRecentInventoryMovements(repository)(
          limit: 25,
        ).first;

        expect(result, isEmpty);
        expect(repository.requestedLimit, 25);
      },
    );

    test('GetInventoryStock forwards the product identifier', () async {
      final result = await GetInventoryStock(repository)('product-001');

      expect(result, 2500);
      expect(repository.requestedProductId, 'product-001');
    });

    test('WatchInventoryStock forwards the product identifier', () async {
      final result = await WatchInventoryStock(repository)('product-002').first;

      expect(result, 1250);
      expect(repository.requestedProductId, 'product-002');
    });

    test(
      'GetInventoryMovementHistory forwards the product identifier',
      () async {
        final result = await GetInventoryMovementHistory(repository)(
          'product-003',
        );

        expect(result, isEmpty);
        expect(repository.requestedProductId, 'product-003');
      },
    );
  });
}

class _FakeInventoryRepository implements InventoryRepository {
  bool watchInventoryCalled = false;
  int? requestedLimit;
  String? requestedProductId;

  @override
  Stream<List<InventoryStock>> watchInventory() {
    watchInventoryCalled = true;
    return Stream.value(<InventoryStock>[]);
  }

  @override
  Stream<List<InventoryMovementEntry>> watchRecentMovements({int limit = 100}) {
    requestedLimit = limit;
    return Stream.value(<InventoryMovementEntry>[]);
  }

  @override
  Future<int> getStock(String productId) async {
    requestedProductId = productId;
    return 2500;
  }

  @override
  Stream<int> watchStock(String productId) {
    requestedProductId = productId;
    return Stream.value(1250);
  }

  @override
  Future<List<InventoryMovement>> getMovementHistory(String productId) async {
    requestedProductId = productId;
    return <InventoryMovement>[];
  }

  @override
  Future<String> registerMovement({
    required String productId,
    required movementType,
    required int quantityMilliUnits,
    required String reason,
    String? reference,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> correctMovement({
    required String originalMovementId,
    required String reason,
    String? reference,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> correctMovementInTransaction({
    required String originalMovementId,
    required String reason,
    String? reference,
  }) {
    throw UnimplementedError();
  }
}
