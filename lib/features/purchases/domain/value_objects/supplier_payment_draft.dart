import '../errors/purchase_errors.dart';

final class SupplierPaymentDraft {
  SupplierPaymentDraft({
    required this.purchaseId,
    required this.amountMinorUnits,
    required String currencyCode,
    required this.paymentDate,
    required String paymentMethod,
    String? reference,
    String? notes,
  })  : currencyCode = currencyCode.trim().toUpperCase(),
        paymentMethod = paymentMethod.trim(),
        reference = _normalizeOptional(reference),
        notes = _normalizeOptional(notes) {
    if (purchaseId.trim().isEmpty) {
      throw const InvalidSupplierPayment(
        'El identificador de la compra es obligatorio.',
      );
    }

    if (amountMinorUnits <= 0) {
      throw const InvalidSupplierPayment(
        'El importe del pago debe ser mayor que cero.',
      );
    }

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(this.currencyCode)) {
      throw const InvalidSupplierPayment(
        'El código de moneda no es válido.',
      );
    }

    if (this.paymentMethod.isEmpty || this.paymentMethod.length > 40) {
      throw const InvalidSupplierPayment(
        'El método de pago es obligatorio y no puede superar 40 caracteres.',
      );
    }
  }

  final String purchaseId;
  final int amountMinorUnits;
  final String currencyCode;
  final DateTime paymentDate;
  final String paymentMethod;
  final String? reference;
  final String? notes;

  static String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}