import '../../../purchases/domain/purchase_calculation_service.dart';
import '../entities/sale.dart';
import '../entities/sale_detail.dart';
import '../entities/sale_payment.dart';
import '../entities/sale_refund.dart';
import '../enums/sale_status.dart';
import '../sale_payment_service.dart';

/// Contrato de acceso a las ventas, independiente de la persistencia.
abstract interface class SalesRepository {
  Stream<List<Sale>> watchAll();

  Stream<List<Sale>> watchByStatus(SaleStatus status);

  Future<Sale?> findById(String id);

  Stream<List<SaleDetail>> watchDetails(String saleId);

  Future<List<SaleDetail>> getDetails(String saleId);

  Stream<List<SalePayment>> watchPayments(String saleId);

  Future<List<SalePayment>> getPayments(String saleId);

  Stream<List<SaleRefund>> watchRefunds(String saleId);

  Future<List<SaleRefund>> getRefunds(String saleId);

  Future<String> createDraft({
    String? customerId,
    required DateTime saleDate,
    required String currencyCode,
    required SalePaymentType paymentType,
    String? documentNumber,
    String? notes,
  });

  Future<void> updateDraftHeader({
    required String saleId,
    String? customerId,
    required DateTime saleDate,
    required String currencyCode,
    required SalePaymentType paymentType,
    String? documentNumber,
    String? notes,
  });

  Future<String> addDetail({
    required String saleId,
    required String productId,
    required int quantityMilliUnits,
    required int unitPriceMinorUnits,
    PurchaseAdjustmentInput discount =
        const PurchaseAdjustmentInput.fixed(0),
    PurchaseAdjustmentInput tax = const PurchaseAdjustmentInput.fixed(0),
  });

  Future<void> updateDetail({
    required String saleId,
    required String detailId,
    required String productId,
    required int quantityMilliUnits,
    required int unitPriceMinorUnits,
    PurchaseAdjustmentInput discount =
        const PurchaseAdjustmentInput.fixed(0),
    PurchaseAdjustmentInput tax = const PurchaseAdjustmentInput.fixed(0),
  });

  Future<void> removeDetail({
    required String saleId,
    required String detailId,
  });

  Future<void> deleteDraft(String saleId);

  Future<PurchaseCalculationResult?> recalculateDraft(String saleId);

  Future<void> confirmSale({
    required String saleId,
    int initialPaymentMinorUnits = 0,
    String initialPaymentMethod = 'cash',
    DateTime? paymentDate,
    String? paymentReference,
    String? paymentNotes,
  });

  Future<void> cancelSale({
    required String saleId,
    required String reason,
  });

  Future<String> registerPayment({
    required String saleId,
    required int amountMinorUnits,
    required String currencyCode,
    required DateTime paymentDate,
    required String paymentMethod,
    String? reference,
    String? notes,
  });

  Future<String> registerRefund({
    required String saleId,
    required int amountMinorUnits,
    required String currencyCode,
    required DateTime refundDate,
    required String refundMethod,
    String? reference,
    String? notes,
  });

  Future<int> getRefundedAmount(String saleId);

  Future<int> getRefundableBalance(String saleId);

  Future<int> getPaidAmount(String saleId);

  Future<int> getOutstandingBalance(String saleId);

  Future<SalePaymentSummary> getPaymentSummary(String saleId);
}
