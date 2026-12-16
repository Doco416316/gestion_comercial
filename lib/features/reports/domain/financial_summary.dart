
/// Resumen financiero de un período.
///
/// Todos los importes están expresados en unidades monetarias menores
/// de la moneda base de la aplicación.
class FinancialSummary {
  final DateTime startDate;
  final DateTime endDate;

  final String baseCurrencyCode;
  final String baseCurrencySymbol;
  final int baseCurrencyDecimalDigits;

  final int confirmedSalesCount;
  final int salesTotalBaseMinorUnits;

  final int confirmedPurchasesCount;
  final int purchasesTotalBaseMinorUnits;

  final int collectionsBaseMinorUnits;
  final int refundsBaseMinorUnits;
  final int supplierPaymentsBaseMinorUnits;

  const FinancialSummary({
    required this.startDate,
    required this.endDate,
    required this.baseCurrencyCode,
    required this.baseCurrencySymbol,
    required this.baseCurrencyDecimalDigits,
    required this.confirmedSalesCount,
    required this.salesTotalBaseMinorUnits,
    required this.confirmedPurchasesCount,
    required this.purchasesTotalBaseMinorUnits,
    required this.collectionsBaseMinorUnits,
    required this.refundsBaseMinorUnits,
    required this.supplierPaymentsBaseMinorUnits,
  });

  /// Flujo neto de efectivo del período:
  /// cobros - devoluciones - pagos a proveedores.
  int get netCashFlowBaseMinorUnits =>
      collectionsBaseMinorUnits -
      refundsBaseMinorUnits -
      supplierPaymentsBaseMinorUnits;
}
