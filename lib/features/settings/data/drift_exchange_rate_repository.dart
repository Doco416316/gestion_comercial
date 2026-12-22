import 'package:decimal/decimal.dart';

import '../../../../core/domain/entities/exchange_rate.dart';
import '../domain/repositories/exchange_rate_repository.dart' as domain;
import 'exchange_rate_repository.dart' as legacy;
import 'mappers/exchange_rate_mapper.dart';

final class DriftExchangeRateRepository
    implements domain.ExchangeRateRepository {
  DriftExchangeRateRepository(this._legacyRepository);

  final legacy.ExchangeRateRepository _legacyRepository;

  @override
  Future<String> registerRate({
    required String currencyCode,
    required Decimal rateToBase,
    required DateTime effectiveAt,
  }) {
    return _legacyRepository.registerRate(
      currencyCode: currencyCode,
      rateToBase: rateToBase,
      effectiveAt: effectiveAt,
    );
  }

  @override
  Stream<List<ExchangeRate>> watchRates(String currencyCode) {
    return _legacyRepository
        .watchRates(currencyCode)
        .map(
          (rows) =>
              rows.map(ExchangeRateMapper.fromDrift).toList(growable: false),
        );
  }

  @override
  Future<ExchangeRate?> findById(String id) async {
    final row = await _legacyRepository.findById(id);
    return row == null ? null : ExchangeRateMapper.fromDrift(row);
  }

  @override
  Future<ExchangeRate?> findApplicableRate({
    required String currencyCode,
    required DateTime date,
  }) async {
    final row = await _legacyRepository.findApplicableRate(
      currencyCode: currencyCode,
      date: date,
    );
    return row == null ? null : ExchangeRateMapper.fromDrift(row);
  }

  @override
  Future<Decimal?> getRateToBaseForDate({
    required String currencyCode,
    required DateTime date,
  }) {
    return _legacyRepository.getRateToBaseForDate(
      currencyCode: currencyCode,
      date: date,
    );
  }
}
