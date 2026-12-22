import '../../domain/entities/sale_line_catalog.dart';
import '../../domain/repositories/sale_line_catalog_repository.dart';

class GetSaleLineCatalog {
  const GetSaleLineCatalog(this._repository);

  final SaleLineCatalogRepository _repository;

  Future<SaleLineCatalog> call(String currencyCode) {
    return _repository.getCatalog(currencyCode);
  }
}
