import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../data/currency_repository.dart' as legacy_currency;
import '../../data/drift_currency_repository.dart';
import '../../data/drift_exchange_rate_repository.dart';
import '../../data/exchange_rate_repository.dart' as legacy_exchange_rate;
import '../../domain/repositories/currency_repository.dart';
import '../../domain/repositories/exchange_rate_repository.dart';
import '../../application/use_cases/create_currency.dart';
import '../../application/use_cases/update_currency.dart';
import '../../application/use_cases/set_currency_active.dart';
import '../../application/use_cases/set_base_currency.dart';
import '../../application/use_cases/register_exchange_rate.dart';
import '../../application/use_cases/get_currencies.dart';
import '../../application/use_cases/get_currency_by_code.dart';
import '../../application/use_cases/watch_currency_rates.dart';
import '../../application/use_cases/get_applicable_exchange_rate.dart';

// Repositories: composition of the domain contracts and Drift adapters.

final currencyRepositoryProvider = Provider<CurrencyRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return DriftCurrencyRepository(legacy_currency.CurrencyRepository(database));
});

final exchangeRateRepositoryProvider = Provider<ExchangeRateRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return DriftExchangeRateRepository(
    legacy_exchange_rate.ExchangeRateRepository(database),
  );
});

// Currency use cases.

final createCurrencyProvider = Provider<CreateCurrency>((ref) {
  return CreateCurrency(ref.watch(currencyRepositoryProvider));
});

final updateCurrencyProvider = Provider<UpdateCurrency>((ref) {
  return UpdateCurrency(ref.watch(currencyRepositoryProvider));
});

final setCurrencyActiveProvider = Provider<SetCurrencyActive>((ref) {
  return SetCurrencyActive(ref.watch(currencyRepositoryProvider));
});

final setBaseCurrencyProvider = Provider<SetBaseCurrency>((ref) {
  return SetBaseCurrency(ref.watch(currencyRepositoryProvider));
});

final getCurrenciesProvider = Provider<GetCurrencies>((ref) {
  return GetCurrencies(ref.watch(currencyRepositoryProvider));
});

final getCurrencyByCodeProvider = Provider<GetCurrencyByCode>((ref) {
  return GetCurrencyByCode(ref.watch(currencyRepositoryProvider));
});

// Exchange rate use cases.

final registerExchangeRateProvider = Provider<RegisterExchangeRate>((ref) {
  return RegisterExchangeRate(ref.watch(exchangeRateRepositoryProvider));
});

final watchCurrencyRatesProvider = Provider<WatchCurrencyRates>((ref) {
  return WatchCurrencyRates(ref.watch(exchangeRateRepositoryProvider));
});

final getApplicableExchangeRateProvider = Provider<GetApplicableExchangeRate>((
  ref,
) {
  return GetApplicableExchangeRate(ref.watch(exchangeRateRepositoryProvider));
});

// Reactive presentation providers.

final settingsCurrenciesProvider = StreamProvider((ref) {
  return ref.watch(getCurrenciesProvider).execute();
});

final currencyRatesProvider = StreamProvider.family((ref, String code) {
  return ref.watch(watchCurrencyRatesProvider).execute(code);
});
