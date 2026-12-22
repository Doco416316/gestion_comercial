import '../../../domain/repositories/sales_repository.dart';

class GetSaleRefundedAmount {
  const GetSaleRefundedAmount(this._repository);

  final SalesRepository _repository;

  Future<int> call(String saleId) {
    return _repository.getRefundedAmount(saleId);
  }
}
