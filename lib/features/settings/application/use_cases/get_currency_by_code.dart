import '../../../../core/domain/entities/currency.dart';
import '../../domain/repositories/currency_repository.dart';

/// Busca una moneda por su código.
final class GetCurrencyByCode {
  const GetCurrencyByCode(this._repository);

  final CurrencyRepository _repository;

  Future<Currency?> execute(String code) {
    return _repository.findByCode(code);
  }
}
