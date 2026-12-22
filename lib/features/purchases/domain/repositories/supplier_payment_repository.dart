import '../entities/supplier_payment.dart';
import '../value_objects/supplier_payment_draft.dart';

abstract interface class SupplierPaymentRepository {
  Future<String> registerPayment(SupplierPaymentDraft draft);

  Stream<List<SupplierPayment>> watchByPurchase(String purchaseId);

  Future<List<SupplierPayment>> getByPurchase(String purchaseId);

  Future<int> getPaidAmount(String purchaseId);

  Future<int> getOutstandingBalance(String purchaseId);
}
