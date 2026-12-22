import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sales_repository.dart';

class GetSale {
  const GetSale(this._repository);

  final SalesRepository _repository;

  Future<Sale?> call(String id) => _repository.findById(id);
}
