import '../enums/customer_type.dart';
import '../errors/customer_errors.dart';

/// Criterios de consulta del directorio de clientes.
///
/// searchText se compara parcialmente contra nombre, nombre comercial,
/// tipo de documento, número de documento, teléfono y correo electrónico.
final class CustomerQuery {
  CustomerQuery({
    String? searchText,
    this.customerType,
    this.includeInactive = false,
    this.page = 1,
    this.pageSize = 50,
  }) : searchText = _normalizeSearch(searchText) {
    if (page < 1 || pageSize < 1 || pageSize > 200) {
      throw const InvalidCustomerQuery();
    }
  }

  final String? searchText;
  final CustomerType? customerType;
  final bool includeInactive;
  final int page;
  final int pageSize;

  static String? _normalizeSearch(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
