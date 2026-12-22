import '../../../domain/entities/sale_detail.dart';
import '../../../domain/repositories/sales_repository.dart';

class WatchSaleDetails {
  const WatchSaleDetails(this._repository);

  final SalesRepository _repository;

  Stream<List<SaleDetail>> call(String saleId) {
    return _repository.watchDetails(saleId);
  }
}
