import '../../domain/repositories/currency_repository.dart';

/// Actualiza los datos editables de una moneda.
final class UpdateCurrency {
  const UpdateCurrency(this._repository);

  final CurrencyRepository _repository;

  Future<void> execute({
    required String code,
    required String name,
    required String symbol,
    required int decimalDigits,
  }) {
    return _repository.updateDetails(
      code: code,
      name: name,
      symbol: symbol,
      decimalDigits: decimalDigits,
    );
  }
}
