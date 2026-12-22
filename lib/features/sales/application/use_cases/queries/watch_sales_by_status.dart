import '../../../domain/entities/sale.dart';
import '../../../domain/enums/sale_status.dart';
import '../../../domain/repositories/sales_repository.dart';

class WatchSalesByStatus {
  const WatchSalesByStatus(this._repository);

  final SalesRepository _repository;

  Stream<List<Sale>> call(SaleStatus status) {
    return _repository.watchByStatus(status);
  }
}
