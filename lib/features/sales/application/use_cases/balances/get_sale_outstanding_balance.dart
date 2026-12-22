import '../../../domain/repositories/sales_repository.dart';

class GetSaleOutstandingBalance {
  const GetSaleOutstandingBalance(this._repository);

  final SalesRepository _repository;

  Future<int> call(String saleId) {
    return _repository.getOutstandingBalance(saleId);
  }
}
