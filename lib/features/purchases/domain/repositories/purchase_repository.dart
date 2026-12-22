import '../entities/purchase.dart';
import '../entities/purchase_detail.dart';
import '../enums/purchase_status.dart';
import '../purchase_calculation_service.dart';
import '../value_objects/purchase_detail_draft.dart';
import '../value_objects/purchase_draft.dart';

abstract interface class PurchaseRepository {
  Stream<List<Purchase>> watchAll();

  Stream<List<Purchase>> watchByStatus(PurchaseStatus status);

  Future<Purchase?> findById(String purchaseId);

  Stream<List<PurchaseDetail>> watchDetails(String purchaseId);

  Future<List<PurchaseDetail>> getDetails(String purchaseId);

  Future<String> createDraft(PurchaseDraft draft);

  Future<void> updateDraftHeader({
    required String purchaseId,
    required PurchaseDraft draft,
  });

  Future<String> addDetail({
    required String purchaseId,
    required PurchaseDetailDraft draft,
  });

  Future<void> updateDetail({
    required String purchaseId,
    required String detailId,
    required PurchaseDetailDraft draft,
  });

  Future<void> removeDetail({
    required String purchaseId,
    required String detailId,
  });

  Future<PurchaseCalculationResult?> recalculateDraft(
    String purchaseId,
  );

  Future<void> confirmPurchase(String purchaseId);

  Future<void> cancelPurchase({
    required String purchaseId,
    required String reason,
  });

  Future<void> deleteDraft(String purchaseId);
}