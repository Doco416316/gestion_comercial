import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/sales_evolution.dart';

class SalesEvolutionRepository {
  final AppDatabase _database;

  SalesEvolutionRepository(this._database);

  static final BigInt _maxSqliteInteger = BigInt.parse(
    '9223372036854775807',
  );

  Stream<SalesEvolution> watchEvolution({
    required DateTime startDate,
    required DateTime endDate,
    required SalesEvolutionGranularity granularity,
  }) {
    if (startDate.isAfter(endDate)) {
      throw ArgumentError(
        'La fecha inicial no puede ser posterior a la fecha final.',
      );
    }

    final start = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    final end = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
    );

    final endExclusive = DateTime(
      end.year,
      end.month,
      end.day + 1,
    );

    final query = _database.customSelect(
      '''
      SELECT
        b.code AS base_currency_code,
        b.symbol AS base_currency_symbol,
        b.decimal_digits AS base_decimal_digits,
        s.id AS sale_id,
        s.sale_date AS sale_date,
        s.currency_code AS sale_currency_code,
        s.exchange_rate_to_base_snapshot AS exchange_rate_snapshot,
        s.total_minor_units AS total_minor_units,
        c.decimal_digits AS source_decimal_digits
      FROM currencies b
      LEFT JOIN sales s
        ON s.status = 'confirmed'
        AND s.sale_date >= ?
        AND s.sale_date < ?
      LEFT JOIN currencies c
        ON c.code = s.currency_code
      WHERE b.is_base = 1
      ORDER BY s.sale_date ASC
      ''',
      variables: [
        Variable<DateTime>(start),
        Variable<DateTime>(endExclusive),
      ],
      readsFrom: {
        _database.sales,
        _database.currencies,
      },
    );

    return query.watch().map((rows) {
      if (rows.isEmpty) {
        throw StateError('No hay una moneda base configurada.');
      }

      final metadata = rows.first;

      final baseCurrencyCode =
          metadata.read<String>('base_currency_code');
      final baseCurrencySymbol =
          metadata.read<String>('base_currency_symbol');
      final baseDecimalDigits =
          metadata.read<int>('base_decimal_digits');

      final totalsByPeriod = <DateTime, BigInt>{};
      final countsByPeriod = <DateTime, int>{};

      for (final row in rows) {
        final saleId = row.read<String?>('sale_id');

        // La consulta devuelve una fila aunque no existan ventas.
        if (saleId == null) {
          continue;
        }

        final saleDate = row.read<DateTime>('sale_date');
        final currencyCode =
            row.read<String>('sale_currency_code');
        final exchangeRateSnapshot =
            row.read<String>('exchange_rate_snapshot');
        final amountMinorUnits =
            row.read<int>('total_minor_units');
        final sourceDecimalDigits =
            row.read<int?>('source_decimal_digits');

        if (sourceDecimalDigits == null) {
          throw StateError(
            'No se encontró la moneda histórica $currencyCode.',
          );
        }

        final convertedAmount = _convertToBaseMinorUnits(
          amountMinorUnits: amountMinorUnits,
          currencyCode: currencyCode,
          exchangeRateSnapshot: exchangeRateSnapshot,
          sourceDecimalDigits: sourceDecimalDigits,
          baseDecimalDigits: baseDecimalDigits,
        );

        final period = _periodStart(saleDate, granularity);

        totalsByPeriod.update(
          period,
          (current) => current + BigInt.from(convertedAmount),
          ifAbsent: () => BigInt.from(convertedAmount),
        );

        countsByPeriod.update(
          period,
          (current) => current + 1,
          ifAbsent: () => 1,
        );
      }

      final firstPeriod = _periodStart(start, granularity);
      final lastPeriod = _periodStart(end, granularity);

      final points = <SalesEvolutionPoint>[];

      var currentPeriod = firstPeriod;

      while (!currentPeriod.isAfter(lastPeriod)) {
        final total = totalsByPeriod[currentPeriod] ?? BigInt.zero;

        points.add(
          SalesEvolutionPoint(
            periodStart: currentPeriod,
            salesCount: countsByPeriod[currentPeriod] ?? 0,
            totalBaseMinorUnits: _checkedInteger(total),
          ),
        );

        currentPeriod = _nextPeriod(currentPeriod, granularity);
      }

      return SalesEvolution(
        startDate: start,
        endDate: end,
        baseCurrencyCode: baseCurrencyCode,
        baseCurrencySymbol: baseCurrencySymbol,
        baseCurrencyDecimalDigits: baseDecimalDigits,
        granularity: granularity,
        points: List.unmodifiable(points),
      );
    });
  }

  DateTime _periodStart(
    DateTime date,
    SalesEvolutionGranularity granularity,
  ) {
    switch (granularity) {
      case SalesEvolutionGranularity.day:
        return DateTime(date.year, date.month, date.day);

      case SalesEvolutionGranularity.week:
        final day = DateTime(date.year, date.month, date.day);
        return day.subtract(Duration(days: day.weekday - 1));

      case SalesEvolutionGranularity.month:
        return DateTime(date.year, date.month);
    }
  }

  DateTime _nextPeriod(
    DateTime period,
    SalesEvolutionGranularity granularity,
  ) {
    switch (granularity) {
      case SalesEvolutionGranularity.day:
        return DateTime(period.year, period.month, period.day + 1);

      case SalesEvolutionGranularity.week:
        return DateTime(period.year, period.month, period.day + 7);

      case SalesEvolutionGranularity.month:
        return DateTime(period.year, period.month + 1);
    }
  }

  int _convertToBaseMinorUnits({
    required int amountMinorUnits,
    required String currencyCode,
    required String exchangeRateSnapshot,
    required int sourceDecimalDigits,
    required int baseDecimalDigits,
  }) {
    if (amountMinorUnits < 0) {
      throw StateError(
        'Se encontró un importe negativo en una venta.',
      );
    }

    final exchangeRate = Decimal.tryParse(exchangeRateSnapshot);

    if (exchangeRate == null || exchangeRate <= Decimal.zero) {
      throw StateError(
        'La tasa histórica de $currencyCode no es válida.',
      );
    }

    final converted = (
      Decimal.fromInt(amountMinorUnits) * exchangeRate
    ).shift(baseDecimalDigits - sourceDecimalDigits);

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
