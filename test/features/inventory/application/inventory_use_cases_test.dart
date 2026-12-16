import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/inventory/application/use_cases/correct_inventory_movement.dart';
import 'package:gestion_comercial/features/inventory/application/use_cases/register_inventory_movement.dart';
import 'package:gestion_comercial/features/inventory/domain/entities/inventory_movement.dart';
import 'package:gestion_comercial/features/inventory/domain/entities/inventory_movement_entry.dart';
import 'package:gestion_comercial/features/inventory/domain/entities/inventory_stock.dart';
import 'package:gestion_comercial/features/inventory/domain/enums/inventory_movement_type.dart';
import 'package:gestion_comercial/features/inventory/domain/repositories/inventory_repository.dart';

void main() {
  late _FakeInventoryRepository repository;

  setUp(() {
    repository = _FakeInventoryRepository();
  });

  group('Inventory application use cases', () {
    test('RegisterInventoryMovement forwards all arguments', () async {
      final result = await RegisterInventoryMovement(repository)(
        productId: 'product-001',
        movementType: InventoryMovementType.entry,
        quantityMilliUnits: 2500,
        reason: 'Recepción de mercancía',
        reference: 'REF-001',
      );

      expect(result, 'movement-created');
      expect(repository.registeredProductId, 'product-001');
      expect(repository.registeredMovementType, InventoryMovementType.entry);
      expect(repository.registeredQuantity, 2500);
      expect(repository.registeredReason, 'Recepción de mercancía');
      expect(repository.registeredReference, 'REF-001');
    });

    test('CorrectInventoryMovement forwards all arguments', () async {
      final result = await CorrectInventoryMovement(repository)(
        originalMovementId: 'movement-001',
        reason: 'Corrección de inventario',
        reference: 'COR-001',
      );

      expect(result, 'correction-created');
      expect(repository.correctedMovementId, 'movement-001');
      expect(repository.correctionReason, 'Corrección de inventario');
      expect(repository.correctionReference, 'COR-001');
    });

    test('RegisterInventoryMovement preserves a null reference', () async {
      await RegisterInventoryMovement(repository)(
        productId: 'product-002',
        movementType: InventoryMovementType.exit,
        quantityMilliUnits: 1000,
        reason: 'Salida',
      );

      expect(repository.registeredReference, isNull);
    });

    test('CorrectInventoryMovement preserves a null reference', () async {
      await CorrectInventoryMovement(repository)(
        originalMovementId: 'movement-002',
        reason: 'Corrección',
      );

      expect(repository.correctionReference, isNull);
    });
  });
}

class _FakeInventoryRepository implements InventoryRepository {
  String? registeredProductId;
  InventoryMovementType? registeredMovementType;
  int? registeredQuantity;
  String? registeredReason;
  String? registeredReference;

  String? correctedMovementId;
  String? correctionReason;
  String? correctionReference;

  @override
  Future<String> registerMovement({
    required String productId,
    required InventoryMovementType movementType,
    required int quantityMilliUnits,
    required String reason,
    String? reference,
  }) async {
    registeredProductId = productId;
    registeredMovementType = movementType;
    registeredQuantity = quantityMilliUnits;
    registeredReason = reason;
    registeredReference = reference;
    return 'movement-created';
  }

  @override
  Future<String> correctMovement({
    required String originalMovementId,
    required String reason,
    String? reference,
  }) async {
    correctedMovementId = originalMovementId;
    correctionReason = reason;
    correctionReference = reference;
    return 'correction-created';
  }

  @override
  Stream<List<InventoryStock>> watchInventory() {
    return Stream.value(<InventoryStock>[]);
  }

  @override
  Stream<List<InventoryMovementEntry>> watchRecentMovements({
    int limit = 100,
  }) {
    return Stream.value(<InventoryMovementEntry>[]);
  }

  @override
  Future<int> getStock(String productId) async => 0;

  @override
  Stream<int> watchStock(String productId) => Stream.value(0);

  @override
  Future<List<InventoryMovement>> getMovementHistory(String productId) async {
    return <InventoryMovement>[];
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