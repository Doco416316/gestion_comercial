class ProductPrice {
  const ProductPrice({
    required this.productId,
    required this.currencyCode,
    required this.amountMinorUnits,
    required this.updatedAt,
  });

  final String productId;
  final String currencyCode;
  final int amountMinorUnits;
  final DateTime updatedAt;
}
