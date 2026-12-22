import '../../../domain/enums/sale_payment_type.dart';
import '../../../domain/repositories/sales_repository.dart';

class UpdateSaleDraftHeader {
  const UpdateSaleDraftHeader(this._repository);

  final SalesRepository _repository;

  Future<void> call({
    required String saleId,
    String? customerId,
    required DateTime saleDate,
    required String currencyCode,
    required SalePaymentType paymentType,
    String? documentNumber,
    String? notes,
  }) {
    return _repository.updateDraftHeader(
      saleId: saleId,
      customerId: customerId,
      saleDate: saleDate,
      currencyCode: currencyCode,
      paymentType: paymentType,
      documentNumber: documentNumber,
      notes: notes,
    );
  }
}
