import '../errors/purchase_errors.dart';

final class PurchaseDraft {
  PurchaseDraft({
    required this.supplierId,
    required this.purchaseDate,
    required String currencyCode,
    String? documentNumber,
    String? notes,
  })  : currencyCode = currencyCode.trim().toUpperCase(),
        documentNumber = _normalizeOptional(documentNumber),
        notes = _normalizeOptional(notes) {
    if (supplierId.trim().isEmpty) {
      throw const InvalidPurchaseDraft(
        'El identificador del proveedor es obligatorio.',
      );
    }

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(this.currencyCode)) {
      throw const InvalidPurchaseDraft(
        'El código de moneda debe contener tres letras.',
      );
    }
  }

  final String supplierId;
  final DateTime purchaseDate;
  final String currencyCode;
  final String? documentNumber;
  final String? notes;

  static String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}