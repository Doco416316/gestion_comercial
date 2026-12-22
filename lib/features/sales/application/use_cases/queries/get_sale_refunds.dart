import '../../../domain/entities/sale_refund.dart';
import '../../../domain/repositories/sales_repository.dart';

class GetSaleRefunds {
  const GetSaleRefunds(this._repository);

  final SalesRepository _repository;

  Future<List<SaleRefund>> call(String saleId) {
    return _repository.getRefunds(saleId);
  }
}
