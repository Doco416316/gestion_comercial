import '../../../../core/domain/entities/currency.dart';

abstract interface class SaleCurrencyRepository {
  Stream<List<Currency>> watchActiveCurrencies();
}
