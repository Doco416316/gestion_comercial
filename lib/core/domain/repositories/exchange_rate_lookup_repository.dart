import 'package:decimal/decimal.dart';

abstract interface class ExchangeRateLookupRepository {
  Future<Decimal?> getRateToBaseForDate({
    required String currencyCode,
    required DateTime date,
  });
}
