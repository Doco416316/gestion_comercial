/// Error base para las reglas y operaciones del dominio Proveedores.
sealed class SupplierException implements Exception {
  const SupplierException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class InvalidSupplierName extends SupplierException {
  const InvalidSupplierName()
    : super(
        'El nombre del proveedor es obligatorio y no puede superar '
        'los 150 caracteres.',
      );
}

final class SupplierNotFound extends SupplierException {
  const SupplierNotFound() : super('El proveedor solicitado no existe.');
}
