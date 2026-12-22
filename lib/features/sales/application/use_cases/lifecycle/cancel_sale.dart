import '../../../domain/repositories/sales_repository.dart';

class CancelSale {
  const CancelSale(this._repository);

  final SalesRepository _repository;

  Future<void> call({
    required String saleId,
    required String reason,
  }) {
    return _repository.cancelSale(
      saleId: saleId,
      reason: reason,
    );
  }
}