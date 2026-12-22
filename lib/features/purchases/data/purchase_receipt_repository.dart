import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/value_objects/purchase_receipt_line_input.dart';
import '../domain/errors/purchase_errors.dart';

export '../domain/value_objects/purchase_receipt_line_input.dart'
    show PurchaseReceiptLineInput;

/// Gestiona las recepciones parciales y completas de compras.
///
/// Cada recepciÃƒÂ³n y sus movimientos de inventario se registran
/// dentro de una ÃƒÂºnica transacciÃƒÂ³n.
///
/// Los movimientos de inventario son insertados antes de los
/// detalles de recepciÃƒÂ³n para respetar la inmutabilidad de estos.
class PurchaseReceiptRepository {
  PurchaseReceiptRepository(this._database);

  final AppDatabase _database;

  static const Uuid _uuid = Uuid();

  /// Registra una recepciÃƒÂ³n completa o parcial.
  ///
  /// Reglas:
  /// - La compra debe estar confirmada.
  /// - Debe contener al menos una lÃƒÂ­nea.
  /// - No se permiten lÃƒÂ­neas duplicadas.
  /// - La cantidad recibida debe ser positiva.
  /// - No se puede superar la cantidad pendiente.
  /// - Los productos que controlan inventario generan
  ///   un movimiento de entrada.
  /// - Los productos que no controlan inventario no generan
  ///   movimientos.
  /// - Toda la operaciÃƒÂ³n es atÃƒÂ³mica.
  Future<String> createReceipt({
    required String purchaseId,
    required List<PurchaseReceiptLineInput> lines,
    DateTime? receivedAt,
    String? reference,
    String? notes,
  }) async {
    if (purchaseId.trim().isEmpty) {
      throw ArgumentError('El identificador de la compra es obligatorio.');
    }

    if (lines.isEmpty) {
      throw ArgumentError(
        'La recepciÃƒÂ³n debe contener al menos una lÃƒÂ­nea.',
      );
    }

    final normalizedReference = _normalizeOptional(reference);
    final normalizedNotes = _normalizeOptional(notes);

    final detailIds = <String>{};

    for (final line in lines) {
      try {
        line.validate();
      } on InvalidPurchaseReceipt catch (error) {
        throw ArgumentError(error.message);
      }

      if (!detailIds.add(line.purchaseDetailId)) {
        throw ArgumentError(
          'No se permiten lÃƒÂ­neas duplicadas en una misma recepciÃƒÂ³n.',
        );
      }
    }

    final receiptId = _uuid.v4();
    final date = receivedAt ?? DateTime.now();

    await _database.transaction(() async {
      final purchase = await (_database.select(
        _database.purchases,
      )..where((table) => table.id.equals(purchaseId))).getSingleOrNull();

      if (purchase == null) {
        throw StateError('La compra no existe.');
      }

      if (purchase.status != 'confirmed') {
        throw StateError('Solo se pueden recibir compras confirmadas.');
      }

      final purchaseDetails = await (_database.select(
        _database.purchaseDetails,
      )..where((table) => table.purchaseId.equals(purchaseId))).get();

      final detailsById = {
        for (final detail in purchaseDetails) detail.id: detail,
      };

      final receivedQuantities = await getReceivedQuantities(purchaseId);

      await _database
          .into(_database.purchaseReceipts)
          .insert(
            PurchaseReceiptsCompanion.insert(
              id: receiptId,
              purchaseId: purchaseId,
              receivedAt: date,
              reference: Value(normalizedReference),
              notes: Value(normalizedNotes),
            ),
          );

      for (final line in lines) {
        final detail = detailsById[line.purchaseDetailId];

        if (detail == null) {
          throw StateError(
            'El detalle ${line.purchaseDetailId} no pertenece a la compra.',
          );
        }

        final alreadyReceived = receivedQuantities[line.purchaseDetailId] ?? 0;
        final pending = detail.quantityMilliUnits - alreadyReceived;

        if (line.quantityMilliUnits > pending) {
          throw StateError(
            'La cantidad recibida supera la cantidad pendiente del producto '
            '${detail.productNameSnapshot}.',
          );
        }

        final product =
            await (_database.select(_database.products)
                  ..where((table) => table.id.equals(detail.productId)))
                .getSingleOrNull();

        if (product == null) {
          throw StateError('El producto de la compra ya no existe.');
        }

        if (!product.isActive && product.trackInventory) {
          throw StateError(
            'No se puede recibir un producto inactivo que controla inventario.',
          );
        }

        String? inventoryMovementId;

        if (product.trackInventory) {
          inventoryMovementId = _uuid.v4();

          await _database
              .into(_database.inventoryMovements)
              .insert(
                InventoryMovementsCompanion.insert(
                  id: inventoryMovementId,
                  productId: detail.productId,
                  movementType: 'entry',
                  quantityMilliUnits: line.quantityMilliUnits,
                  reason:
                      'RecepciÃƒÂ³n de compra ${detail.productNameSnapshot}',
                  reference: Value(
                    'receipt:$receiptId;detail:${line.purchaseDetailId}',
                  ),
                  createdAt: Value(date),
                ),
              );
        }

        await _database
            .into(_database.purchaseReceiptDetails)
            .insert(
              PurchaseReceiptDetailsCompanion.insert(
                id: _uuid.v4(),
                receiptId: receiptId,
                purchaseDetailId: line.purchaseDetailId,
                quantityMilliUnits: line.quantityMilliUnits,
                inventoryMovementId: Value(inventoryMovementId),
              ),
            );
      }
    });

    return receiptId;
  }

  Stream<List<PurchaseReceipt>> watchByPurchase(String purchaseId) {
    return (_database.select(_database.purchaseReceipts)
          ..where((table) => table.purchaseId.equals(purchaseId))
          ..orderBy([
            (table) => OrderingTerm.desc(table.receivedAt),
            (table) => OrderingTerm.desc(table.createdAt),
          ]))
        .watch();
  }

  Future<List<PurchaseReceipt>> getByPurchase(String purchaseId) {
    return (_database.select(_database.purchaseReceipts)
          ..where((table) => table.purchaseId.equals(purchaseId))
          ..orderBy([
            (table) => OrderingTerm.desc(table.receivedAt),
            (table) => OrderingTerm.desc(table.createdAt),
          ]))
        .get();
  }

  Future<List<PurchaseReceiptDetail>> getReceiptDetails(String receiptId) {
    return (_database.select(
      _database.purchaseReceiptDetails,
    )..where((table) => table.receiptId.equals(receiptId))).get();
  }

  Future<Map<String, int>> getReceivedQuantities(String purchaseId) async {
    final query = _database.select(_database.purchaseReceiptDetails).join([
      innerJoin(
        _database.purchaseReceipts,
        _database.purchaseReceipts.id.equalsExp(
          _database.purchaseReceiptDetails.receiptId,
        ),
      ),
    ])..where(_database.purchaseReceipts.purchaseId.equals(purchaseId));

    final rows = await query.get();
    final quantities = <String, int>{};

    for (final row in rows) {
      final detail = row.readTable(_database.purchaseReceiptDetails);
      quantities.update(
        detail.purchaseDetailId,
        (current) => current + detail.quantityMilliUnits,
        ifAbsent: () => detail.quantityMilliUnits,
      );
    }

    return quantities;
  }

  static String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
