import 'package:gestion_comercial/core/database/app_database.dart';

import '../domain/entities/purchase_receipt.dart' as domain_receipt;
import '../domain/entities/purchase_receipt_detail.dart' as domain_detail;
import '../domain/repositories/purchase_receipt_repository.dart' as domain;
import '../domain/value_objects/purchase_receipt_line_input.dart';
import 'mappers/purchase_receipt_mapper.dart';
import 'purchase_receipt_repository.dart' as legacy;

final class DriftPurchaseReceiptRepository
    implements domain.PurchaseReceiptRepository {
  DriftPurchaseReceiptRepository(AppDatabase database)
    : _repository = legacy.PurchaseReceiptRepository(database);

  final legacy.PurchaseReceiptRepository _repository;

  @override
  Future<String> createReceipt({
    required String purchaseId,
    required List<PurchaseReceiptLineInput> lines,
    DateTime? receivedAt,
    String? reference,
    String? notes,
  }) {
    return _repository.createReceipt(
      purchaseId: purchaseId,
      lines: lines,
      receivedAt: receivedAt,
      reference: reference,
      notes: notes,
    );
  }

  @override
  Stream<List<domain_receipt.PurchaseReceipt>> watchByPurchase(
    String purchaseId,
  ) {
    return _repository
        .watchByPurchase(purchaseId)
        .map(
          (rows) =>
              rows.map(PurchaseReceiptMapper.fromDrift).toList(growable: false),
        );
  }

  @override
  Future<List<domain_receipt.PurchaseReceipt>> getByPurchase(
    String purchaseId,
  ) async {
    final rows = await _repository.getByPurchase(purchaseId);

    return rows.map(PurchaseReceiptMapper.fromDrift).toList(growable: false);
  }

  @override
  Future<List<domain_detail.PurchaseReceiptDetail>> getReceiptDetails(
    String receiptId,
  ) async {
    final rows = await _repository.getReceiptDetails(receiptId);

    return rows
        .map(PurchaseReceiptMapper.detailFromDrift)
        .toList(growable: false);
  }

  @override
  Future<Map<String, int>> getReceivedQuantities(String purchaseId) {
    return _repository.getReceivedQuantities(purchaseId);
  }
}
