import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sales_repository.dart';

class WatchSales {
  const WatchSales(this._repository);

  final SalesRepository _repository;

  Stream<List<Sale>> call() => _repository.watchAll();
}
