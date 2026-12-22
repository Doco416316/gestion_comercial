import '../../purchases/domain/purchase_calculation_service.dart';
import '../domain/entities/sale.dart' as domain;
import '../domain/entities/sale_detail.dart' as domain;
import '../domain/entities/sale_payment.dart' as domain;
import '../domain/entities/sale_refund.dart' as domain;
import '../domain/enums/sale_status.dart';
import '../domain/repositories/sales_repository.dart' as contract;
import '../domain/sale_payment_service.dart';
import 'mappers/sale_mapper.dart';
import 'mappers/sale_detail_mapper.dart';
import 'mappers/sale_payment_mapper.dart';
import 'mappers/sale_refund_mapper.dart';
import 'sales_repository.dart' as legacy;

/// Adaptador del repositorio de ventas al contrato del dominio.
///
/// Conserva el repositorio transaccional existente como implementación
/// de persistencia durante la migración gradual.
final class DriftSalesRepository implements contract.SalesRepository {
  DriftSalesRepository(this._legacy);

  final legacy.SalesRepository _legacy;

  @override
  Stream<List<domain.Sale>> watchAll() {
    return _legacy.watchAll().map(
      (rows) => rows.map(SaleMapper.fromDrift).toList(growable: false),
    );
  }

  @override
  Stream<List<domain.Sale>> watchByStatus(SaleStatus status) {
    return _legacy
        .watchByStatus(status.name)
        .map((rows) => rows.map(SaleMapper.fromDrift).toList(growable: false));
  }

  @override
  Future<domain.Sale?> findById(String id) async {
    final row = await _legacy.findById(id);
    return row == null ? null : SaleMapper.fromDrift(row);
  }

  @override
  Stream<List<domain.SaleDetail>> watchDetails(String saleId) {
    return _legacy
        .watchDetails(saleId)
        .map(
          (rows) =>
              rows.map(SaleDetailMapper.fromDrift).toList(growable: false),
        );
  }

  @override
  Future<List<domain.SaleDetail>> getDetails(String saleId) async {
    final rows = await _legacy.getDetails(saleId);
    return rows.map(SaleDetailMapper.fromDrift).toList(growable: false);
  }

  @override
  Stream<List<domain.SalePayment>> watchPayments(String saleId) {
    return _legacy
        .watchPayments(saleId)
        .map(
          (rows) =>
              rows.map(SalePaymentMapper.fromDrift).toList(growable: false),
        );
  }

  @override
  Future<List<domain.SalePayment>> getPayments(String saleId) async {
    final rows = await _legacy.getPayments(saleId);
    return rows.map(SalePaymentMapper.fromDrift).toList(growable: false);
  }

  @override
  Stream<List<domain.SaleRefund>> watchRefunds(String saleId) {
    return _legacy
        .watchRefunds(saleId)
        .map(
          (rows) =>
              rows.map(SaleRefundMapper.fromDrift).toList(growable: false),
        );
  }

  @override
  Future<List<domain.SaleRefund>> getRefunds(String saleId) async {
    final rows = await _legacy.getRefunds(saleId);
    return rows.map(SaleRefundMapper.fromDrift).toList(growable: false);
  }

  @override
  Future<String> createDraft({
    String? customerId,
    required DateTime saleDate,
    required String currencyCode,
    required SalePaymentType paymentType,
    String? documentNumber,
    String? notes,
  }) {
    return _legacy.createDraft(
      customerId: customerId,
      saleDate: saleDate,
      currencyCode: currencyCode,
      paymentType: paymentType,
      documentNumber: documentNumber,
      notes: notes,
    );
  }

  @override
  Future<void> updateDraftHeader({
    required String saleId,
    String? customerId,
    required DateTime saleDate,
    required String currencyCode,
    required SalePaymentType paymentType,
    String? documentNumber,
    String? notes,
  }) {
    return _legacy.updateDraftHeader(
      saleId: saleId,
      customerId: customerId,
      saleDate: saleDate,
      currencyCode: currencyCode,
      paymentType: paymentType,
      documentNumber: documentNumber,
      notes: notes,
    );
  }

  @override
  Future<String> addDetail({
    required String saleId,
    required String productId,
    required int quantityMilliUnits,
    required int unitPriceMinorUnits,
    PurchaseAdjustmentInput discount = const PurchaseAdjustmentInput.fixed(0),
    PurchaseAdjustmentInput tax = const PurchaseAdjustmentInput.fixed(0),
  }) {
    return _legacy.addDetail(
      saleId: saleId,
      productId: productId,
      quantityMilliUnits: quantityMilliUnits,
      unitPriceMinorUnits: unitPriceMinorUnits,
      discount: discount,
      tax: tax,
    );
  }

  @override
  Future<void> updateDetail({
    required String saleId,
    required String detailId,
    required String productId,
    required int quantityMilliUnits,
    required int unitPriceMinorUnits,
    PurchaseAdjustmentInput discount = const PurchaseAdjustmentInput.fixed(0),
    PurchaseAdjustmentInput tax = const PurchaseAdjustmentInput.fixed(0),
  }) {
    return _legacy.updateDetail(
      saleId: saleId,
      detailId: detailId,
      productId: productId,
      quantityMilliUnits: quantityMilliUnits,
      unitPriceMinorUnits: unitPriceMinorUnits,
      discount: discount,
      tax: tax,
    );
  }

  @override
  Future<void> removeDetail({
    required String saleId,
    required String detailId,
  }) {
    return _legacy.removeDetail(saleId: saleId, detailId: detailId);
  }

  @override
  Future<void> deleteDraft(String saleId) {
    return _legacy.deleteDraft(saleId);
  }

  @override
  Future<PurchaseCalculationResult?> recalculateDraft(String saleId) {
    return _legacy.recalculateDraft(saleId);
  }

  @override
  Future<void> confirmSale({
    required String saleId,
    int initialPaymentMinorUnits = 0,
    String initialPaymentMethod = 'cash',
    DateTime? paymentDate,
    String? paymentReference,
    String? paymentNotes,
  }) {
    return _legacy.confirmSale(
      saleId: saleId,
      initialPaymentMinorUnits: initialPaymentMinorUnits,
      initialPaymentMethod: initialPaymentMethod,
      paymentDate: paymentDate,
      paymentReference: paymentReference,
      paymentNotes: paymentNotes,
    );
  }

  @override
  Future<void> cancelSale({required String saleId, required String reason}) {
    return _legacy.cancelSale(saleId: saleId, reason: reason);
  }

  @override
  Future<String> registerPayment({
    required String saleId,
    required int amountMinorUnits,
    required String currencyCode,
    required DateTime paymentDate,
    required String paymentMethod,
    String? reference,
    String? notes,
  }) {
    return _legacy.registerPayment(
      saleId: saleId,
      amountMinorUnits: amountMinorUnits,
      currencyCode: currencyCode,
      paymentDate: paymentDate,
      paymentMethod: paymentMethod,
      reference: reference,
      notes: notes,
    );
  }

  @override
  Future<String> registerRefund({
    required String saleId,
    required int amountMinorUnits,
    required String currencyCode,
    required DateTime refundDate,
    required String refundMethod,
    String? reference,
    String? notes,
  }) {
    return _legacy.registerRefund(
      saleId: saleId,
      amountMinorUnits: amountMinorUnits,
      currencyCode: currencyCode,
      refundDate: refundDate,
      refundMethod: refundMethod,
      reference: reference,
      notes: notes,
    );
  }

  @override
  Future<int> getRefundedAmount(String saleId) {
    return _legacy.getRefundedAmount(saleId);
  }

  @override
  Future<int> getRefundableBalance(String saleId) {
    return _legacy.getRefundableBalance(saleId);
  }

  @override
  Future<int> getPaidAmount(String saleId) {
    return _legacy.getPaidAmount(saleId);
  }

  @override
  Future<int> getOutstandingBalance(String saleId) {
    return _legacy.getOutstandingBalance(saleId);
  }

  @override
  Future<SalePaymentSummary> getPaymentSummary(String saleId) {
    return _legacy.getPaymentSummary(saleId);
  }
}
