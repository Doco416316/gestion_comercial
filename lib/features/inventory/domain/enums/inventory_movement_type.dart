enum InventoryMovementType {
  entry('entry'),
  exit('exit'),
  positiveAdjustment('positive_adjustment'),
  negativeAdjustment('negative_adjustment'),
  customerReturn('customer_return'),
  supplierReturn('supplier_return');

  const InventoryMovementType(this.databaseValue);

  /// Valor persistido actualmente en SQLite.
  final String databaseValue;

  /// Indica si el movimiento incrementa las existencias.
  bool get increasesStock {
    return switch (this) {
      InventoryMovementType.entry ||
      InventoryMovementType.positiveAdjustment ||
      InventoryMovementType.customerReturn => true,
      InventoryMovementType.exit ||
      InventoryMovementType.negativeAdjustment ||
      InventoryMovementType.supplierReturn => false,
    };
  }

  /// Devuelve el tipo inverso utilizado para compensar un movimiento.
  InventoryMovementType get inverse {
    return switch (this) {
      InventoryMovementType.entry => InventoryMovementType.exit,
      InventoryMovementType.exit => InventoryMovementType.entry,
      InventoryMovementType.positiveAdjustment =>
        InventoryMovementType.negativeAdjustment,
      InventoryMovementType.negativeAdjustment =>
        InventoryMovementType.positiveAdjustment,
      InventoryMovementType.customerReturn =>
        InventoryMovementType.supplierReturn,
      InventoryMovementType.supplierReturn =>
        InventoryMovementType.customerReturn,
    };
  }

  static InventoryMovementType? fromDatabaseValue(String value) {
    for (final type in InventoryMovementType.values) {
      if (type.databaseValue == value) {
        return type;
      }
    }

    return null;
  }
}
