import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/reports/presentation/reports_currency_formatter.dart';

void main() {
  group('ReportsCurrencyFormatter', () {
    test('formats thousands and decimal digits', () {
      expect(
        ReportsCurrencyFormatter.format(
          amountMinorUnits: 123456,
          currencySymbol: '\u20B1',
          decimalDigits: 2,
        ),
        '\u20B1 1.234,56',
      );
    });

    test('preserves precision for the maximum SQLite integer', () {
      expect(
        ReportsCurrencyFormatter.format(
          amountMinorUnits: 9223372036854775807,
          currencySymbol: 'CUP',
          decimalDigits: 2,
        ),
        'CUP 92.233.720.368.547.758,07',
      );
    });

    test('formats negative values without losing the sign', () {
      expect(
        ReportsCurrencyFormatter.format(
          amountMinorUnits: -123456,
          currencySymbol: '\u20B1',
          decimalDigits: 2,
        ),
        '-\u20B1 1.234,56',
      );
    });

    test('formats currencies without decimal digits', () {
      expect(
        ReportsCurrencyFormatter.format(
          amountMinorUnits: 123456,
          currencySymbol: '\u00A5',
          decimalDigits: 0,
        ),
        '\u00A5 123.456',
      );
    });

    test('preserves all four fractional digits', () {
      expect(
        ReportsCurrencyFormatter.format(
          amountMinorUnits: 123456,
          currencySymbol: 'U',
          decimalDigits: 4,
        ),
        'U 12,3456',
      );
    });

    test('formats zero correctly', () {
      expect(
        ReportsCurrencyFormatter.format(
          amountMinorUnits: 0,
          currencySymbol: '\u20B1',
          decimalDigits: 2,
        ),
        '\u20B1 0,00',
      );
    });

    test('rejects decimal digits outside the supported range', () {
      expect(
        () => ReportsCurrencyFormatter.format(
          amountMinorUnits: 100,
          currencySymbol: '\u20B1',
          decimalDigits: -1,
        ),
        throwsArgumentError,
      );

      expect(
        () => ReportsCurrencyFormatter.format(
          amountMinorUnits: 100,
          currencySymbol: '\u20B1',
          decimalDigits: 5,
        ),
        throwsArgumentError,
      );
    });
  });
}
