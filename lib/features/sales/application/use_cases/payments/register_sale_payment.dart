import '../../../domain/repositories/sales_repository.dart';

class RegisterSalePayment {
  const RegisterSalePayment(this._repository);

  final SalesRepository _repository;

  Future<String> call({
    required String saleId,
    required int amountMinorUnits,
    required String currencyCode,
    required DateTime paymentDate,
    required String paymentMethod,
    String? reference,
    String? notes,
  }) {
    return _repository.registerPayment(
      saleId: saleId,
      amountMinorUnits: amountMinorUnits,
      currencyCode: currencyCode,
      paymentDate: paymentDate,
      paymentMethod: paymentMethod,
      reference: reference,
      notes: notes,
    );
  }
}
