import '../../../domain/entities/sale_payment.dart';
import '../../../domain/repositories/sales_repository.dart';

class WatchSalePayments {
  const WatchSalePayments(this._repository);

  final SalesRepository _repository;

  Stream<List<SalePayment>> call(String saleId) {
    return _repository.watchPayments(saleId);
  }
}
