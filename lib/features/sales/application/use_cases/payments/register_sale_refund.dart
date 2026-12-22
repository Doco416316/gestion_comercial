import '../../../domain/repositories/sales_repository.dart';

class RegisterSaleRefund {
  const RegisterSaleRefund(this._repository);

  final SalesRepository _repository;

  Future<String> call({
    required String saleId,
    required int amountMinorUnits,
    required String currencyCode,
    required DateTime refundDate,
    required String refundMethod,
    String? reference,
    String? notes,
  }) {
    return _repository.registerRefund(
      saleId: saleId,
      amountMinorUnits: amountMinorUnits,
      currencyCode: currencyCode,
      refundDate: refundDate,
      refundMethod: refundMethod,
      reference: reference,
      notes: notes,
    );
  }
}
