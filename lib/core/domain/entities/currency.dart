final class Currency {
  const Currency({
    required this.code,
    required this.name,
    required this.symbol,
    required this.decimalDigits,
    required this.isActive,
    required this.isBase,
    required this.createdAt,
  });

  final String code;
  final String name;
  final String symbol;
  final int decimalDigits;
  final bool isActive;
  final bool isBase;
  final DateTime createdAt;
}
