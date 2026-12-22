import '../../domain/repositories/currency_repository.dart';

/// Cambia el estado de activación de una moneda.
final class SetCurrencyActive {
  const SetCurrencyActive(this._repository);

  final CurrencyRepository _repository;

  Future<void> execute(String code, bool active) {
    return _repository.setActive(code, active);
  }
}
