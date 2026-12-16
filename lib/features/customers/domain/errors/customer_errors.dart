/// Error base para las reglas y operaciones del dominio Clientes.
sealed class CustomerException implements Exception {
  const CustomerException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class InvalidCustomerType extends CustomerException {
  const InvalidCustomerType()
    : super('El tipo de cliente debe ser individual o business.');
}

final class InvalidCustomerName extends CustomerException {
  const InvalidCustomerName()
    : super('El nombre es obligatorio y no puede superar 150 caracteres.');
}

final class IncompleteCustomerDocument extends CustomerException {
  const IncompleteCustomerDocument()
    : super('El tipo y número de documento deben proporcionarse juntos.');
}

final class DuplicateCustomerDocument extends CustomerException {
  const DuplicateCustomerDocument()
    : super('Ya existe un cliente con ese tipo y número de documento.');
}

final class CustomerNotFound extends CustomerException {
  const CustomerNotFound() : super('El cliente solicitado no existe.');
}

final class InvalidCustomerQuery extends CustomerException {
  const InvalidCustomerQuery()
    : super('Los parámetros de búsqueda de clientes no son válidos.');
}
