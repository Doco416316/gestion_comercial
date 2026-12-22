import '../../domain/repositories/currency_repository.dart';

/// Establece la moneda base.
final class SetBaseCurrency {
  const SetBaseCurrency(this._repository);

  final CurrencyRepository _repository;

  Future<void> execute(String code) {
    return _repository.setBaseCurrency(code);
  }
}
