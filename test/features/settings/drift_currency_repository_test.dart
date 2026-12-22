import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/core/database/app_database.dart'
    hide Currency;
import 'package:gestion_comercial/core/domain/entities/currency.dart';
import 'package:gestion_comercial/features/settings/data/currency_repository.dart'
    as legacy;
import 'package:gestion_comercial/features/settings/data/drift_currency_repository.dart';

void main() {
  late AppDatabase database;
  late DriftCurrencyRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DriftCurrencyRepository(legacy.CurrencyRepository(database));
  });

  tearDown(() async {
    await database.close();
  });

  test('watchAll devuelve entidades de dominio ordenadas por código', () async {
    await repository.create(code: 'USD', name: 'Dólar', symbol: r'$');
    await repository.create(code: 'CUP', name: 'Peso cubano', symbol: '₱');

    final currencies = await repository.watchAll().first;

    expect(currencies, hasLength(2));
    expect(currencies.map((currency) => currency.code), ['CUP', 'USD']);
    expect(currencies.first, isA<Currency>());
  });

  test('findByCode devuelve la entidad de dominio', () async {
    await repository.create(code: 'USD', name: 'Dólar', symbol: r'$');

    final currency = await repository.findByCode(' usd ');

    expect(currency, isA<Currency>());
    expect(currency!.code, 'USD');
    expect(currency.name, 'Dólar');
    expect(currency.decimalDigits, 2);
    expect(currency.isActive, isTrue);
  });

  test('create conserva las validaciones existentes', () async {
    await expectLater(
      repository.create(code: 'US', name: 'Dólar', symbol: r'$'),
      throwsArgumentError,
    );
  });

  test('updateDetails conserva la operación de edición', () async {
    await repository.create(code: 'USD', name: 'Dólar', symbol: r'$');

    await repository.updateDetails(
      code: 'USD',
      name: 'Dólar estadounidense',
      symbol: r'US$',
      decimalDigits: 2,
    );

    final currency = await repository.findByCode('USD');

    expect(currency!.name, 'Dólar estadounidense');
    expect(currency.symbol, r'US$');
  });

  test('setActive conserva la protección de la moneda base', () async {
    await repository.create(code: 'CUP', name: 'Peso cubano', symbol: '₱');
    await repository.setBaseCurrency('CUP');

    await expectLater(
      repository.setActive('CUP', false),
      throwsA(isA<StateError>()),
    );
  });

  test('setBaseCurrency actualiza la moneda base', () async {
    await repository.create(code: 'CUP', name: 'Peso cubano', symbol: '₱');
    await repository.create(code: 'USD', name: 'Dólar', symbol: r'$');

    await repository.setBaseCurrency('USD');

    final currency = await repository.findByCode('USD');

    expect(currency!.isBase, isTrue);
  });
}
