import '../errors/supplier_errors.dart';

/// Datos editables para crear o actualizar un proveedor.
///
/// Los valores opcionales se normalizan eliminando espacios exteriores
/// y convirtiendo cadenas vacías en null.
final class SupplierDraft {
  SupplierDraft({
    required String name,
    String? taxId,
    String? phone,
    String? email,
    String? address,
    String? notes,
  }) : name = name.trim(),
       taxId = _normalizeOptional(taxId),
       phone = _normalizeOptional(phone),
       email = _normalizeOptional(email),
       address = _normalizeOptional(address),
       notes = _normalizeOptional(notes) {
    _validate();
  }

  final String name;
  final String? taxId;
  final String? phone;
  final String? email;
  final String? address;
  final String? notes;

  static String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  void _validate() {
    if (name.isEmpty || name.length > 150) {
      throw const InvalidSupplierName();
    }
  }
}
