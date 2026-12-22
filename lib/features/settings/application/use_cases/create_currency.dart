import '../../domain/repositories/currency_repository.dart';

/// Registra una moneda.
final class CreateCurrency {
  const CreateCurrency(this._repository);

  final CurrencyRepository _repository;

  Future<void> execute({
    required String code,
    required String name,
    required String symbol,
    int decimalDigits = 2,
  }) {
    return _repository.create(
      code: code,
      name: name,
      symbol: symbol,
      decimalDigits: decimalDigits,
    );
  }
}
