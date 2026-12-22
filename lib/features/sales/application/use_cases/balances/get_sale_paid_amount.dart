import '../../../domain/repositories/sales_repository.dart';

class GetSalePaidAmount {
  const GetSalePaidAmount(this._repository);

  final SalesRepository _repository;

  Future<int> call(String saleId) {
    return _repository.getPaidAmount(saleId);
  }
}
