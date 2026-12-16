/// Tipos de cliente admitidos por Comtix.
enum CustomerType {
  individual,
  business;

  /// Valor utilizado por la persistencia y los contratos de comunicación.
  String get value => name;

  /// Convierte el valor persistido o recibido desde una API al tipo de dominio.
  static CustomerType fromValue(String value) {
    return switch (value) {
      'individual' => CustomerType.individual,
      'business' => CustomerType.business,
      _ => throw FormatException('Tipo de cliente no válido: $value'),
    };
  }
}
