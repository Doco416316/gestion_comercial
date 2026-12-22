import '../../../domain/repositories/sales_repository.dart';

class GetSaleRefundableBalance {
  const GetSaleRefundableBalance(this._repository);

  final SalesRepository _repository;

  Future<int> call(String saleId) {
    return _repository.getRefundableBalance(saleId);
  }
}
