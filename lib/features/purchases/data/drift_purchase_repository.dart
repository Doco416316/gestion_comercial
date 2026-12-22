import 'package:gestion_comercial/core/database/app_database.dart';

import '../domain/entities/purchase.dart' as purchase_domain;
import '../domain/entities/purchase_detail.dart' as detail_domain;
import '../domain/purchase_calculation_service.dart';
import '../domain/repositories/purchase_repository.dart' as domain;
import '../domain/value_objects/purchase_detail_draft.dart';
import '../domain/value_objects/purchase_draft.dart';
import '../domain/enums/purchase_status.dart';
import 'mappers/purchase_mapper.dart';
import 'purchase_repository.dart' as legacy;

final class DriftPurchaseRepository implements domain.PurchaseRepository {
  DriftPurchaseRepository(
    AppDatabase database, {
    PurchaseCalculationService? calculationService,
  }) : _repository = legacy.PurchaseRepository(
         database,
         calculationService: calculationService,
       );

  final legacy.PurchaseRepository _repository;

  @override
  Stream<List<purchase_domain.Purchase>> watchAll() {
    return _repository.watchAll().map(
      (rows) => rows.map(PurchaseMapper.fromDrift).toList(growable: false),
    );
  }

  @override
  Stream<List<purchase_domain.Purchase>> watchByStatus(PurchaseStatus status) {
    return _repository
        .watchByStatus(status.databaseValue)
        .map(
          (rows) => rows.map(PurchaseMapper.fromDrift).toList(growable: false),
        );
  }

  @override
  Future<purchase_domain.Purchase?> findById(String purchaseId) async {
    final row = await _repository.findById(purchaseId);
    return row == null ? null : PurchaseMapper.fromDrift(row);
  }

  @override
  Stream<List<detail_domain.PurchaseDetail>> watchDetails(String purchaseId) {
    return _repository
        .watchDetails(purchaseId)
        .map(
          (rows) =>
              rows.map(PurchaseMapper.detailFromDrift).toList(growable: false),
        );
  }

  @override
  Future<List<detail_domain.PurchaseDetail>> getDetails(
    String purchaseId,
  ) async {
    final rows = await _repository.getDetails(purchaseId);
    return rows.map(PurchaseMapper.detailFromDrift).toList(growable: false);
  }

  @override
  Future<String> createDraft(PurchaseDraft draft) {
    return _repository.createDraft(
      supplierId: draft.supplierId,
      purchaseDate: draft.purchaseDate,
      currencyCode: draft.currencyCode,
      documentNumber: draft.documentNumber,
      notes: draft.notes,
    );
  }

  @override
  Future<void> updateDraftHeader({
    required String purchaseId,
    required PurchaseDraft draft,
  }) {
    return _repository.updateDraftHeader(
      purchaseId: purchaseId,
      supplierId: draft.supplierId,
      purchaseDate: draft.purchaseDate,
      currencyCode: draft.currencyCode,
      documentNumber: draft.documentNumber,
      notes: draft.notes,
    );
  }

  @override
  Future<String> addDetail({
    required String purchaseId,
    required PurchaseDetailDraft draft,
  }) {
    return _repository.addDetail(
      purchaseId: purchaseId,
      productId: draft.productId,
      quantityMilliUnits: draft.quantityMilliUnits,
      unitCostMinorUnits: draft.unitCostMinorUnits,
      discount: draft.discount,
      tax: draft.tax,
    );
  }

  @override
  Future<void> updateDetail({
    required String purchaseId,
    required String detailId,
    required PurchaseDetailDraft draft,
  }) {
    return _repository.updateDetail(
      purchaseId: purchaseId,
      detailId: detailId,
      productId: draft.productId,
      quantityMilliUnits: draft.quantityMilliUnits,
      unitCostMinorUnits: draft.unitCostMinorUnits,
      discount: draft.discount,
      tax: draft.tax,
    );
  }

  @override
  Future<void> removeDetail({
    required String purchaseId,
    required String detailId,
  }) {
    return _repository.removeDetail(purchaseId: purchaseId, detailId: detailId);
  }

  @override
  Future<PurchaseCalculationResult?> recalculateDraft(String purchaseId) {
    return _repository.recalculateDraft(purchaseId);
  }

  @override
  Future<void> confirmPurchase(String purchaseId) {
    return _repository.confirmPurchase(purchaseId);
  }

  @override
  Future<void> cancelPurchase({
    required String purchaseId,
    required String reason,
  }) {
    return _repository.cancelPurchase(purchaseId: purchaseId, reason: reason);
  }

  @override
  Future<void> deleteDraft(String purchaseId) {
    return _repository.deleteDraft(purchaseId);
  }
}
