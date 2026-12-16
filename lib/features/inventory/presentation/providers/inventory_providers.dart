import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../application/queries/get_inventory_movement_history.dart';
import '../../application/queries/watch_inventory.dart';
import '../../application/queries/watch_recent_inventory_movements.dart';
import '../../application/use_cases/correct_inventory_movement.dart';
import '../../application/use_cases/register_inventory_movement.dart';
import '../../data/drift_inventory_repository.dart';
import '../../domain/entities/inventory_movement_entry.dart';
import '../../domain/entities/inventory_stock.dart';

final inventoryRepositoryProvider = Provider<DriftInventoryRepository>((ref) {
  return DriftInventoryRepository(ref.watch(appDatabaseProvider));
});

final watchInventoryProvider = Provider<WatchInventory>((ref) {
  return WatchInventory(ref.watch(inventoryRepositoryProvider));
});

final watchRecentInventoryMovementsProvider =
    Provider<WatchRecentInventoryMovements>((ref) {
      return WatchRecentInventoryMovements(
        ref.watch(inventoryRepositoryProvider),
      );
    });

final registerInventoryMovementProvider = Provider<RegisterInventoryMovement>((
  ref,
) {
  return RegisterInventoryMovement(ref.watch(inventoryRepositoryProvider));
});

final correctInventoryMovementProvider = Provider<CorrectInventoryMovement>((
  ref,
) {
  return CorrectInventoryMovement(ref.watch(inventoryRepositoryProvider));
});

final getInventoryMovementHistoryProvider =
    Provider<GetInventoryMovementHistory>((ref) {
      return GetInventoryMovementHistory(
        ref.watch(inventoryRepositoryProvider),
      );
    });

final inventoryStreamProvider = StreamProvider<List<InventoryStock>>((ref) {
  return ref.watch(watchInventoryProvider).call();
});

final recentInventoryMovementsProvider =
    StreamProvider<List<InventoryMovementEntry>>((ref) {
      return ref.watch(watchRecentInventoryMovementsProvider).call();
    });
