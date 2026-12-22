import 'package:gestion_comercial/core/database/app_database.dart' as db;

import '../../domain/entities/purchase_receipt.dart' as receipt_domain;
import '../../domain/entities/purchase_receipt_detail.dart' as detail_domain;

final class PurchaseReceiptMapper {
  const PurchaseReceiptMapper._();

  static receipt_domain.PurchaseReceipt fromDrift(db.PurchaseReceipt row) {
    return receipt_domain.PurchaseReceipt(
      id: row.id,
      purchaseId: row.purchaseId,
      receivedAt: row.receivedAt,
      reference: row.reference,
      notes: row.notes,
      createdAt: row.createdAt,
    );
  }

  static detail_domain.PurchaseReceiptDetail detailFromDrift(
    db.PurchaseReceiptDetail row,
  ) {
    return detail_domain.PurchaseReceiptDetail(
      id: row.id,
      receiptId: row.receiptId,
      purchaseDetailId: row.purchaseDetailId,
      quantityMilliUnits: row.quantityMilliUnits,
      inventoryMovementId: row.inventoryMovementId,
    );
  }
}
