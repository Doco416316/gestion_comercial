enum SalesEvolutionGranularity {
  day,
  week,
  month,
}

class SalesEvolutionPoint {
  final DateTime periodStart;
  final int salesCount;
  final int totalBaseMinorUnits;

  const SalesEvolutionPoint({
    required this.periodStart,
    required this.salesCount,
    required this.totalBaseMinorUnits,
  });
}

class SalesEvolution {
  final DateTime startDate;
  final DateTime endDate;
  final String baseCurrencyCode;
  final String baseCurrencySymbol;
  final int baseCurrencyDecimalDigits;
  final SalesEvolutionGranularity granularity;
  final List<SalesEvolutionPoint> points;

  const SalesEvolution({
    required this.startDate,
    required this.endDate,
    required this.baseCurrencyCode,
    required this.baseCurrencySymbol,
    required this.baseCurrencyDecimalDigits,
    required this.granularity,
    required this.points,
  });

  int get totalSalesCount =>
      points.fold(0, (total, point) => total + point.salesCount);

  int get totalBaseMinorUnits => points.fold(
        0,
        (total, point) => total + point.totalBaseMinorUnits,
      );
}
