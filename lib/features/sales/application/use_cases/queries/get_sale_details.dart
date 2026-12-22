import '../../../domain/entities/sale_detail.dart';
import '../../../domain/repositories/sales_repository.dart';

class GetSaleDetails {
  const GetSaleDetails(this._repository);

  final SalesRepository _repository;

  Future<List<SaleDetail>> call(String saleId) {
    return _repository.getDetails(saleId);
  }
}
