
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/core/database/app_database.dart' as db;
import 'package:gestion_comercial/features/inventory/data/mappers/inventory_mapper.dart';
import 'package:gestion_comercial/features/inventory/domain/enums/inventory_movement_type.dart';
import 'package:gestion_comercial/features/inventory/domain/errors/inventory_errors.dart';

void main() {
  final createdAt = DateTime(2026, 12, 17, 10);
  final updatedAt = DateTime(2026, 12, 17, 11);

  final product = db.Product(
    id: 'producto-001',
    sku: 'PROD-001',
    name: 'Producto de prueba',
    description: 'Descripción de prueba',
    category: 'General',
    unit: 'unidad',
    trackInventory: true,
    isActive: true,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  db.InventoryMovement movement({
    String movementType = 'entry',
  }) {
    return db.InventoryMovement(
      id: 'movimiento-001',
      productId: product.id,
      movementType: movementType,
      quantityMilliUnits: 2500,
      reason: 'Entrada inicial',
      reference: 'REF-001',
      correctionOfId: null,
      createdAt: createdAt,
    );
  }

  group('InventoryMapper', () {
    test('convierte un producto y su saldo a InventoryStock', () {
      final result = InventoryMapper.stockFromDrift(
        product: product,
        quantityMilliUnits: 2500,
      );

      expect(result.product.id, product.id);
      expect(result.product.sku, product.sku);
      expect(result.product.name, product.name);
      expect(result.product.description, product.description);
      expect(result.product.category, product.category);
      expect(result.product.unit, product.unit);
      expect(result.product.trackInventory, isTrue);
      expect(result.product.isActive, isTrue);
      expect(result.product.createdAt, createdAt);
      expect(result.product.updatedAt, updatedAt);
      expect(result.quantityMilliUnits, 2500);
    });

    test('convierte un movimiento persistido al dominio', () {
      final result = InventoryMapper.movementFromDrift(movement());

      expect(result.id, 'movimiento-001');
      expect(result.productId, product.id);
      expect(result.movementType, InventoryMovementType.entry);
      expect(result.quantityMilliUnits, 2500);
      expect(result.reason, 'Entrada inicial');
      expect(result.reference, 'REF-001');
      expect(result.correctionOfId, isNull);
      expect(result.createdAt, createdAt);
    });

    test('conserva la referencia de una corrección', () {
      final result = InventoryMapper.movementFromDrift(
        db.InventoryMovement(
          id: 'movimiento-002',
          productId: product.id,
          movementType: 'exit',
          quantityMilliUnits: 2500,
          reason: 'Corrección',
          correctionOfId: 'movimiento-001',
          createdAt: createdAt,
        ),
      );

      expect(result.movementType, InventoryMovementType.exit);
      expect(result.reference, isNull);
      expect(result.correctionOfId, 'movimiento-001');
    });

    test('rechaza tipos de movimiento desconocidos', () {
      expect(
        () => InventoryMapper.movementFromDrift(
          movement(movementType: 'unknown'),
        ),
        throwsA(isA<InvalidInventoryMovementType>()),
      );
    });

    test('convierte un movimiento con su producto asociado', () {
      final result = InventoryMapper.movementEntryFromDrift(
        movement: movement(),
        product: product,
      );

      expect(result.movement.id, 'movimiento-001');
      expect(result.movement.movementType, InventoryMovementType.entry);
      expect(result.product.id, product.id);
      expect(result.product.name, product.name);
    });
  });
}
