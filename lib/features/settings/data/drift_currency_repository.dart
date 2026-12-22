import '../../../../core/domain/entities/currency.dart';
import '../domain/repositories/currency_repository.dart' as domain;
import 'currency_repository.dart' as legacy;
import 'mappers/currency_mapper.dart';

final class DriftCurrencyRepository implements domain.CurrencyRepository {
  DriftCurrencyRepository(this._legacyRepository);

  final legacy.CurrencyRepository _legacyRepository;

  @override
  Stream<List<Currency>> watchAll() {
    return _legacyRepository.watchAll().map(
      (rows) => rows.map(CurrencyMapper.fromDrift).toList(growable: false),
    );
  }

  @override
  Future<Currency?> findByCode(String code) async {
    final row = await _legacyRepository.findByCode(code);
    return row == null ? null : CurrencyMapper.fromDrift(row);
  }

  @override
  Future<void> create({
    required String code,
    required String name,
    required String symbol,
    int decimalDigits = 2,
  }) {
    return _legacyRepository.create(
      code: code,
      name: name,
      symbol: symbol,
      decimalDigits: decimalDigits,
    );
  }

  @override
  Future<void> updateDetails({
    required String code,
    required String name,
    required String symbol,
    required int decimalDigits,
  }) {
    return _legacyRepository.updateDetails(
      code: code,
      name: name,
      symbol: symbol,
      decimalDigits: decimalDigits,
    );
  }

  @override
  Future<void> setActive(String code, bool active) {
    return _legacyRepository.setActive(code, active);
  }

  @override
  Future<void> setBaseCurrency(String code) {
    return _legacyRepository.setBaseCurrency(code);
  }
}
