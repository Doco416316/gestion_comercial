import 'package:decimal/decimal.dart';

import '../../../../core/domain/entities/exchange_rate.dart';
import '../../../../core/domain/repositories/exchange_rate_lookup_repository.dart';

abstract interface class ExchangeRateRepository
    implements ExchangeRateLookupRepository {
  Future<String> registerRate({
    required String currencyCode,
    required Decimal rateToBase,
    required DateTime effectiveAt,
  });

  Stream<List<ExchangeRate>> watchRates(String currencyCode);

  Future<ExchangeRate?> findById(String id);

  Future<ExchangeRate?> findApplicableRate({
    required String currencyCode,
    required DateTime date,
  });
}
