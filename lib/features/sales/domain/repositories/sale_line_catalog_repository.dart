import '../entities/sale_line_catalog.dart';

/// Puerto de consulta del catálogo utilizado por el formulario de ventas.
abstract interface class SaleLineCatalogRepository {
  Future<SaleLineCatalog> getCatalog(String currencyCode);
}
