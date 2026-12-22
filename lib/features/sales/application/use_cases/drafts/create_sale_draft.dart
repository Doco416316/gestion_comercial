import '../../../domain/enums/sale_payment_type.dart';
import '../../../domain/repositories/sales_repository.dart';

class CreateSaleDraft {
  const CreateSaleDraft(this._repository);

  final SalesRepository _repository;

  Future<String> call({
    String? customerId,
    required DateTime saleDate,
    required String currencyCode,
    required SalePaymentType paymentType,
    String? documentNumber,
    String? notes,
  }) {
    return _repository.createDraft(
      customerId: customerId,
      saleDate: saleDate,
      currencyCode: currencyCode,
      paymentType: paymentType,
      documentNumber: documentNumber,
      notes: notes,
    );
  }
}
