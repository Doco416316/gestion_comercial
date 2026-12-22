import '../../../domain/entities/sale_refund.dart';
import '../../../domain/repositories/sales_repository.dart';

class WatchSaleRefunds {
  const WatchSaleRefunds(this._repository);

  final SalesRepository _repository;

  Stream<List<SaleRefund>> call(String saleId) {
    return _repository.watchRefunds(saleId);
  }
}
