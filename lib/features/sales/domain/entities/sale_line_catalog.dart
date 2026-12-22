import '../../../products/domain/entities/product.dart';

/// Datos de lectura necesarios para agregar una línea a una venta.
final class SaleLineCatalog {
  const SaleLineCatalog({
    required this.products,
    required this.prices,
    required this.stock,
    required this.currencyDigits,
  });

  final List<Product> products;
  final Map<String, int> prices;
  final Map<String, int> stock;
  final int currencyDigits;
}
