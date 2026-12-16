import '../entities/inventory_movement.dart';
import '../entities/inventory_movement_entry.dart';
import '../entities/inventory_stock.dart';
import '../enums/inventory_movement_type.dart';

/// Puerto de acceso al inventario.
///
/// No expone tipos de Drift, Flutter ni infraestructura.
abstract interface class InventoryRepository {
  /// Observa las existencias de los productos activos
  /// que tienen habilitado el control de inventario.
  Stream<List<InventoryStock>> watchInventory();

  /// Observa los movimientos recientes.
  Stream<List<InventoryMovementEntry>> watchRecentMovements({
    int limit = 100,
  });

  /// Obtiene las existencias actuales de un producto.
  ///
  /// Devuelve cero cuando todavía no existe un saldo registrado.
  Future<int> getStock(String productId);

  /// Observa las existencias actuales de un producto.
  ///
  /// Emite cero cuando todavía no existe un saldo registrado.
  Stream<int> watchStock(String productId);

  /// Registra un movimiento y devuelve su identificador.
  Future<String> registerMovement({
    required String productId,
    required InventoryMovementType movementType,
    required int quantityMilliUnits,
    required String reason,
    String? reference,
  });

  /// Corrige un movimiento mediante un movimiento compensatorio.
  ///
  /// La implementación administra su propia transacción.
  Future<String> correctMovement({
    required String originalMovementId,
    required String reason,
    String? reference,
  });

  /// Corrige un movimiento dentro de una transacción ya abierta.
  ///
  /// La implementación NO debe iniciar, confirmar ni cancelar
  /// una transacción propia.
  ///
  /// Permite agrupar la compensación con otras operaciones
  /// comerciales, como la cancelación de una venta.
  Future<String> correctMovementInTransaction({
    required String originalMovementId,
    required String reason,
    String? reference,
  });

  /// Obtiene el historial de movimientos de un producto.
  Future<List<InventoryMovement>> getMovementHistory(String productId);
}