sealed class ProductDomainException implements Exception {
  const ProductDomainException(this.message);

  final String message;

  @override
  String toString() => message;
}

class InvalidProductSku extends ProductDomainException {
  const InvalidProductSku()
    : super('El código SKU es obligatorio y no puede superar 40 caracteres.');
}

class InvalidProductName extends ProductDomainException {
  const InvalidProductName()
    : super('El nombre es obligatorio y no puede superar 120 caracteres.');
}

class InvalidProductUnit extends ProductDomainException {
  const InvalidProductUnit() : super('La unidad de medida es obligatoria.');
}

class InvalidProductPrice extends ProductDomainException {
  const InvalidProductPrice() : super('El precio no puede ser negativo.');
}

class ProductNotFound extends ProductDomainException {
  const ProductNotFound() : super('El producto solicitado no existe.');
}

class DuplicateProductSku extends ProductDomainException {
  const DuplicateProductSku()
    : super('Ya existe un producto con ese código SKU.');
}

class ProductInventoryConfigurationLocked extends ProductDomainException {
  const ProductInventoryConfigurationLocked()
    : super(
        'No se puede modificar la unidad de medida ni el control de '
        'inventario cuando existen movimientos o existencias.',
      );
}

class ProductUnavailable extends ProductDomainException {
  const ProductUnavailable() : super('El producto no existe o está inactivo.');
}

class ProductCurrencyUnavailable extends ProductDomainException {
  const ProductCurrencyUnavailable()
    : super('La moneda no existe o está inactiva.');
}
