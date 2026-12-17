import '../enums/customer_type.dart';
import '../errors/customer_errors.dart';

/// Datos editables para crear o actualizar un cliente.
///
/// Los valores opcionales se normalizan eliminando espacios exteriores y
/// convirtiendo cadenas vacías en null. El correo no se valida aquí: se
/// conserva la validación que actualmente realiza la interfaz.
final class CustomerDraft {
  CustomerDraft({
    required this.customerType,
    required String name,
    String? commercialName,
    String? documentType,
    String? documentNumber,
    String? phone,
    String? email,
    String? address,
    String? municipality,
    String? province,
    String? country,
    String? contactPerson,
    String? notes,
  }) : name = name.trim(),
       commercialName = _normalizeOptional(commercialName),
       documentType = _normalizeOptional(documentType),
       documentNumber = _normalizeOptional(documentNumber),
       phone = _normalizeOptional(phone),
       email = _normalizeOptional(email),
       address = _normalizeOptional(address),
       municipality = _normalizeOptional(municipality),
       province = _normalizeOptional(province),
       country = _normalizeOptional(country),
       contactPerson = _normalizeOptional(contactPerson),
       notes = _normalizeOptional(notes) {
    _validate();
  }

  final CustomerType customerType;
  final String name;
  final String? commercialName;
  final String? documentType;
  final String? documentNumber;
  final String? phone;
  final String? email;
  final String? address;
  final String? municipality;
  final String? province;
  final String? country;
  final String? contactPerson;
  final String? notes;

  static String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  void _validate() {
    if (name.isEmpty || name.length > 150) {
      throw const InvalidCustomerName();
    }

    if ((documentType == null) != (documentNumber == null)) {
      throw const IncompleteCustomerDocument();
    }
  }
}
