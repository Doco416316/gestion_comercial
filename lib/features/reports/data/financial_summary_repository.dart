import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/financial_summary.dart';
import '../domain/repositories/financial_summary_repository.dart' as domain;

/// Consulta y consolida la información financiera de un período.
///
/// Todos los importes devueltos se expresan en unidades monetarias menores
/// de la moneda base. Las conversiones utilizan exclusivamente las tasas
/// históricas almacenadas en cada operación.
class FinancialSummaryRepository implements domain.FinancialSummaryRepository {
  final AppDatabase _database;

  FinancialSummaryRepository(this._database);

  static final BigInt _maxSqliteInteger = BigInt.parse('9223372036854775807');

  /// Obtiene el resumen financiero entre dos fechas, ambas inclusive.
  @override
  Future<FinancialSummary> getSummary({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (startDate.isAfter(endDate)) {
      throw ArgumentError(
        'La fecha inicial no puede ser posterior a la fecha final.',
      );
    }

    final start = DateTime(startDate.year, startDate.month, startDate.day);

    final endExclusive = DateTime(endDate.year, endDate.month, endDate.day + 1);

    final baseCurrency = await (_database.select(
      _database.currencies,
    )..where((row) => row.isBase.equals(true))).getSingleOrNull();

    if (baseCurrency == null) {
      throw StateError('No hay una moneda base configurada.');
    }

    // Se incluyen monedas inactivas porque pueden existir operaciones
    // históricas registradas cuando esas monedas estaban activas.
    final currencies = await _database.select(_database.currencies).get();

    final currenciesByCode = {
      for (final currency in currencies) currency.code: currency,
    };

    final confirmedSales =
        await (_database.select(_database.sales)..where(
              (row) =>
                  row.status.equals('confirmed') &
                  row.saleDate.isBiggerOrEqualValue(start) &
                  row.saleDate.isSmallerThanValue(endExclusive),
            ))
            .get();

    final confirmedPurchases =
        await (_database.select(_database.purchases)..where(
              (row) =>
                  row.status.equals('confirmed') &
                  row.purchaseDate.isBiggerOrEqualValue(start) &
                  row.purchaseDate.isSmallerThanValue(endExclusive),
            ))
            .get();

    // Los cobros y las devoluciones son movimientos financieros
    // independientes. Una cancelación posterior no elimina el dinero
    // recibido ni las devoluciones efectivamente registradas.
    final payments =
        await (_database.select(_database.salePayments)..where(
              (row) =>
                  row.paymentDate.isBiggerOrEqualValue(start) &
                  row.paymentDate.isSmallerThanValue(endExclusive),
            ))
            .get();

    final refunds =
        await (_database.select(_database.saleRefunds)..where(
              (row) =>
                  row.refundDate.isBiggerOrEqualValue(start) &
                  row.refundDate.isSmallerThanValue(endExclusive),
            ))
            .get();

    final supplierPayments =
        await (_database.select(_database.supplierPayments)..where(
              (row) =>
                  row.paymentDate.isBiggerOrEqualValue(start) &
                  row.paymentDate.isSmallerThanValue(endExclusive),
            ))
            .get();

    // Los pagos a proveedores se validan contra compras confirmadas.
    // Se conservan las operaciones históricas fuera del período consultado.
    final confirmedPurchaseIds =
        (await (_database.select(
              _database.purchases,
            )..where((row) => row.status.equals('confirmed'))).get())
            .map((purchase) => purchase.id)
            .toSet();

    var salesTotal = BigInt.zero;
    var purchasesTotal = BigInt.zero;
    var collectionsTotal = BigInt.zero;
    var refundsTotal = BigInt.zero;
    var supplierPaymentsTotal = BigInt.zero;

    for (final sale in confirmedSales) {
      salesTotal += BigInt.from(
        _convertToBaseMinorUnits(
          amountMinorUnits: sale.totalMinorUnits,
          currencyCode: sale.currencyCode,
          exchangeRateSnapshot: sale.exchangeRateToBaseSnapshot,
          currenciesByCode: currenciesByCode,
          baseDecimalDigits: baseCurrency.decimalDigits,
        ),
      );
    }

    for (final purchase in confirmedPurchases) {
      purchasesTotal += BigInt.from(
        _convertToBaseMinorUnits(
          amountMinorUnits: purchase.totalMinorUnits,
          currencyCode: purchase.currencyCode,
          exchangeRateSnapshot: purchase.exchangeRateToBaseSnapshot,
          currenciesByCode: currenciesByCode,
          baseDecimalDigits: baseCurrency.decimalDigits,
        ),
      );
    }

    // Se incluyen todos los cobros registrados en el período.
    // No se filtran por el estado actual de la venta relacionada.
    for (final payment in payments) {
      collectionsTotal += BigInt.from(
        _convertToBaseMinorUnits(
          amountMinorUnits: payment.amountMinorUnits,
          currencyCode: payment.currencyCode,
          exchangeRateSnapshot: payment.exchangeRateToBaseSnapshot,
          currenciesByCode: currenciesByCode,
          baseDecimalDigits: baseCurrency.decimalDigits,
        ),
      );
    }

    // Las devoluciones pertenecen a ventas canceladas y deben
    // contabilizarse aunque esas ventas no aparezcan como confirmadas.
    for (final refund in refunds) {
      refundsTotal += BigInt.from(
        _convertToBaseMinorUnits(
          amountMinorUnits: refund.amountMinorUnits,
          currencyCode: refund.currencyCode,
          exchangeRateSnapshot: refund.exchangeRateToBaseSnapshot,
          currenciesByCode: currenciesByCode,
          baseDecimalDigits: baseCurrency.decimalDigits,
        ),
      );
    }

    for (final payment in supplierPayments) {
      if (!confirmedPurchaseIds.contains(payment.purchaseId)) {
        continue;
      }

      supplierPaymentsTotal += BigInt.from(
        _convertToBaseMinorUnits(
          amountMinorUnits: payment.amountMinorUnits,
          currencyCode: payment.currencyCode,
          exchangeRateSnapshot: payment.exchangeRateToBaseSnapshot,
          currenciesByCode: currenciesByCode,
          baseDecimalDigits: baseCurrency.decimalDigits,
        ),
      );
    }

    return FinancialSummary(
      startDate: start,
      endDate: DateTime(endDate.year, endDate.month, endDate.day),
      baseCurrencyCode: baseCurrency.code,
      baseCurrencySymbol: baseCurrency.symbol,
      baseCurrencyDecimalDigits: baseCurrency.decimalDigits,
      confirmedSalesCount: confirmedSales.length,
      salesTotalBaseMinorUnits: _checkedInteger(salesTotal),
      confirmedPurchasesCount: confirmedPurchases.length,
      purchasesTotalBaseMinorUnits: _checkedInteger(purchasesTotal),
      collectionsBaseMinorUnits: _checkedInteger(collectionsTotal),
      refundsBaseMinorUnits: _checkedInteger(refundsTotal),
      supplierPaymentsBaseMinorUnits: _checkedInteger(supplierPaymentsTotal),
    );
  }

  int _convertToBaseMinorUnits({
    required int amountMinorUnits,
    required String currencyCode,
    required String exchangeRateSnapshot,
    required Map<String, Currency> currenciesByCode,
    required int baseDecimalDigits,
  }) {
    if (amountMinorUnits < 0) {
      throw StateError(
        'Se encontró un importe negativo en un movimiento financiero.',
      );
    }

    final sourceCurrency = currenciesByCode[currencyCode];

    if (sourceCurrency == null) {
      throw StateError('No se encontró la moneda histórica $currencyCode.');
    }

    final exchangeRate = Decimal.tryParse(exchangeRateSnapshot);

    if (exchangeRate == null || exchangeRate <= Decimal.zero) {
      throw StateError('La tasa histórica de $currencyCode no es válida.');
    }

    // Unidades menores de origen × tasa histórica × ajuste de decimales.
    // El resultado queda expresado en unidades menores de la moneda base.
    final converted = (Decimal.fromInt(amountMinorUnits) * exchangeRate).shift(
      baseDecimalDigits - sourceCurrency.decimalDigits,
    );

    return _checkedInteger(converted.round().toBigInt());
  }

  int _checkedInteger(BigInt value) {
    if (value < BigInt.zero || value > _maxSqliteInteger) {
      throw RangeError(
        'El total del informe supera el límite de almacenamiento de SQLite.',
      );
    }

    return value.toInt();
  }
}
