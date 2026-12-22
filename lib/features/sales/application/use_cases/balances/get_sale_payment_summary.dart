import '../../../domain/repositories/sales_repository.dart';
import '../../../domain/sale_payment_service.dart';

class GetSalePaymentSummary {
  const GetSalePaymentSummary(this._repository);

  final SalesRepository _repository;

  Future<SalePaymentSummary> call(String saleId) {
    return _repository.getPaymentSummary(saleId);
  }
}
