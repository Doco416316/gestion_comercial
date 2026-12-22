import '../../../../core/domain/entities/currency.dart';
import '../../domain/repositories/currency_repository.dart';

/// Observa las monedas registradas.
final class GetCurrencies {
  const GetCurrencies(this._repository);

  final CurrencyRepository _repository;

  Stream<List<Currency>> execute() {
    return _repository.watchAll();
  }
}
