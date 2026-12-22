import '../../../../core/domain/entities/exchange_rate.dart';
import '../../domain/repositories/exchange_rate_repository.dart';

/// Observa las tasas registradas para una moneda.
final class WatchCurrencyRates {
  const WatchCurrencyRates(this._repository);

  final ExchangeRateRepository _repository;

  Stream<List<ExchangeRate>> execute(String currencyCode) {
    return _repository.watchRates(currencyCode);
  }
}
