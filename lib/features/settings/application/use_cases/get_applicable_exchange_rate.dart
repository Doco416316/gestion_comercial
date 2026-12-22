import '../../../../core/domain/entities/exchange_rate.dart';
import '../../domain/repositories/exchange_rate_repository.dart';

/// Obtiene la tasa registrada aplicable en una fecha.
final class GetApplicableExchangeRate {
  const GetApplicableExchangeRate(this._repository);

  final ExchangeRateRepository _repository;

  Future<ExchangeRate?> execute({
    required String currencyCode,
    required DateTime date,
  }) {
    return _repository.findApplicableRate(
      currencyCode: currencyCode,
      date: date,
    );
  }
}
