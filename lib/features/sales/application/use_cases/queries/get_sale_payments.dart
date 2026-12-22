import '../../../domain/entities/sale_payment.dart';
import '../../../domain/repositories/sales_repository.dart';

class GetSalePayments {
  const GetSalePayments(this._repository);

  final SalesRepository _repository;

  Future<List<SalePayment>> call(String saleId) {
    return _repository.getPayments(saleId);
  }
}
