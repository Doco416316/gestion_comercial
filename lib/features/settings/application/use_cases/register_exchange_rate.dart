import 'package:decimal/decimal.dart';

import '../../domain/repositories/exchange_rate_repository.dart';

/// Registra una tasa de cambio.
final class RegisterExchangeRate {
  const RegisterExchangeRate(this._repository);

  final ExchangeRateRepository _repository;

  Future<String> execute({
    required String currencyCode,
    required Decimal rateToBase,
    required DateTime effectiveAt,
  }) {
    return _repository.registerRate(
      currencyCode: currencyCode,
      rateToBase: rateToBase,
      effectiveAt: effectiveAt,
    );
  }
}
