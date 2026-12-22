import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/core/database/app_database.dart'
    hide ExchangeRate;
import 'package:gestion_comercial/core/domain/entities/exchange_rate.dart';
import 'package:gestion_comercial/features/settings/data/currency_repository.dart'
    as currency_legacy;
import 'package:gestion_comercial/features/settings/data/drift_exchange_rate_repository.dart';
import 'package:gestion_comercial/features/settings/data/exchange_rate_repository.dart'
    as rate_legacy;

void main() {
  late AppDatabase database;
  late DriftExchangeRateRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());

    final currencies = currency_legacy.CurrencyRepository(database);
    await currencies.create(code: 'CUP', name: 'Peso cubano', symbol: '₱');
    await currencies.create(code: 'USD', name: 'Dólar', symbol: r'$');
    await currencies.setBaseCurrency('CUP');

    repository = DriftExchangeRateRepository(
      rate_legacy.ExchangeRateRepository(database),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('registerRate conserva la tasa decimal exacta', () async {
    final id = await repository.registerRate(
      currencyCode: 'USD',
      rateToBase: Decimal.parse('25.123456'),
      effectiveAt: DateTime(2026, 1, 1),
    );

    final rate = await repository.findById(id);

    expect(rate, isA<ExchangeRate>());
    expect(rate!.rateToBase, Decimal.parse('25.123456'));
    expect(rate.currencyCode, 'USD');
  });

  test('watchRates devuelve entidades de dominio', () async {
    await repository.registerRate(
      currencyCode: 'USD',
      rateToBase: Decimal.parse('25'),
      effectiveAt: DateTime(2026, 1, 1),
    );

    final rates = await repository.watchRates('USD').first;

    expect(rates, hasLength(1));
    expect(rates.first, isA<ExchangeRate>());
    expect(rates.first.rateToBase, Decimal.fromInt(25));
  });

  test('findApplicableRate devuelve la tasa histórica aplicable', () async {
    await repository.registerRate(
      currencyCode: 'USD',
      rateToBase: Decimal.parse('24'),
      effectiveAt: DateTime(2026, 1, 1),
    );
    await repository.registerRate(
      currencyCode: 'USD',
      rateToBase: Decimal.parse('25'),
      effectiveAt: DateTime(2026, 2, 1),
    );

    final rate = await repository.findApplicableRate(
      currencyCode: 'USD',
      date: DateTime(2026, 1, 15),
    );

    expect(rate, isNotNull);
    expect(rate!.rateToBase, Decimal.fromInt(24));
  });

  test('getRateToBaseForDate conserva la consulta decimal', () async {
    await repository.registerRate(
      currencyCode: 'USD',
      rateToBase: Decimal.parse('25.50'),
      effectiveAt: DateTime(2026, 1, 1),
    );

    final rate = await repository.getRateToBaseForDate(
      currencyCode: 'USD',
      date: DateTime(2026, 1, 2),
    );

    expect(rate, Decimal.parse('25.50'));
  });

  test('la moneda base devuelve tasa uno', () async {
    final rate = await repository.getRateToBaseForDate(
      currencyCode: 'CUP',
      date: DateTime(2026, 1, 1),
    );

    expect(rate, Decimal.one);
  });

  test('registerRate conserva la validación de tasa positiva', () async {
    await expectLater(
      repository.registerRate(
        currencyCode: 'USD',
        rateToBase: Decimal.zero,
        effectiveAt: DateTime(2026, 1, 1),
      ),
      throwsArgumentError,
    );
  });
}
