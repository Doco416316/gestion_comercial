import '../entities/customer.dart';

/// Página de resultados devuelta por el repositorio de clientes.
final class CustomerPage {
  const CustomerPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalItems,
  });

  final List<Customer> items;
  final int page;
  final int pageSize;
  final int totalItems;

  int get totalPages => totalItems == 0 ? 0 : (totalItems / pageSize).ceil();
}
