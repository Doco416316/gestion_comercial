
import '../../../../core/database/app_database.dart' as db;
import '../../../products/data/mappers/product_mapper.dart';
import '../../domain/entities/inventory_movement.dart' as domain_movement;
import '../../domain/entities/inventory_movement_entry.dart'
    as domain_entry;
import '../../domain/entities/inventory_stock.dart' as domain_stock;
import '../../domain/enums/inventory_movement_type.dart';
import '../../domain/errors/inventory_errors.dart';

/// Convierte entre los modelos de persistencia y las entidades de inventario.
abstract final class InventoryMapper {
  /// Convierte un producto y su saldo en una existencia del dominio.
  static domain_stock.InventoryStock stockFromDrift({
    required db.Product product,
    required int quantityMilliUnits,
  }) {
    return domain_stock.InventoryStock(
      product: ProductMapper.fromDrift(product),
      quantityMilliUnits: quantityMilliUnits,
    );
  }

  /// Convierte un movimiento persistido en una entidad del dominio.
  static domain_movement.InventoryMovement movementFromDrift(
    db.InventoryMovement data,
  ) {
    final movementType = InventoryMovementType.fromDatabaseValue(
      data.movementType,
    );

    if (movementType == null) {
      throw const InvalidInventoryMovementType();
    }

    return domain_movement.InventoryMovement(
      id: data.id,
      productId: data.productId,
      movementType: movementType,
      quantityMilliUnits: data.quantityMilliUnits,
      reason: data.reason,
      reference: data.reference,
      createdAt: data.createdAt,
      correctionOfId: data.correctionOfId,
    );
  }

  /// Convierte un movimiento y su producto asociado.
  static domain_entry.InventoryMovementEntry movementEntryFromDrift({
    required db.InventoryMovement movement,
    required db.Product product,
  }) {
    return domain_entry.InventoryMovementEntry(
      movement: movementFromDrift(movement),
      product: ProductMapper.fromDrift(product),
    );
  }
}
