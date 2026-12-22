import '../../../domain/repositories/sales_repository.dart';

class ConfirmSale {
  const ConfirmSale(this._repository);

  final SalesRepository _repository;

  Future<void> call({
    required String saleId,
    int initialPaymentMinorUnits = 0,
    String initialPaymentMethod = 'cash',
    DateTime? paymentDate,
    String? paymentReference,
    String? paymentNotes,
  }) {
    return _repository.confirmSale(
      saleId: saleId,
      initialPaymentMinorUnits: initialPaymentMinorUnits,
      initialPaymentMethod: initialPaymentMethod,
      paymentDate: paymentDate,
      paymentReference: paymentReference,
      paymentNotes: paymentNotes,
    );
  }
}
