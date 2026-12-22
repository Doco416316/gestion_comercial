sealed class PurchaseException implements Exception {
  const PurchaseException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class InvalidPurchaseDraft extends PurchaseException {
  const InvalidPurchaseDraft(super.message);
}

final class InvalidPurchaseDetail extends PurchaseException {
  const InvalidPurchaseDetail(super.message);
}

final class InvalidPurchaseReceipt extends PurchaseException {
  const InvalidPurchaseReceipt(super.message);
}

final class InvalidSupplierPayment extends PurchaseException {
  const InvalidSupplierPayment(super.message);
}

final class PurchaseNotFound extends PurchaseException {
  const PurchaseNotFound() : super('La compra solicitada no existe.');
}

final class PurchaseDetailNotFound extends PurchaseException {
  const PurchaseDetailNotFound()
      : super('El detalle solicitado no pertenece a esta compra.');
}