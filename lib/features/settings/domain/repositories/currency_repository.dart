import '../../../../core/domain/entities/currency.dart';

abstract interface class CurrencyRepository {
  Stream<List<Currency>> watchAll();

  Future<Currency?> findByCode(String code);

  Future<void> create({
    required String code,
    required String name,
    required String symbol,
    int decimalDigits = 2,
  });

  Future<void> updateDetails({
    required String code,
    required String name,
    required String symbol,
    required int decimalDigits,
  });

  Future<void> setActive(String code, bool active);

  Future<void> setBaseCurrency(String code);
}
