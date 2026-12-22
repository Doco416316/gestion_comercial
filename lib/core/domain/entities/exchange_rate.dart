import 'package:decimal/decimal.dart';

final class ExchangeRate {
  const ExchangeRate({
    required this.id,
    required this.currencyCode,
    required this.rateToBase,
    required this.effectiveAt,
    required this.createdByUserId,
    required this.createdAt,
  });

  final String id;
  final String currencyCode;
  final Decimal rateToBase;
  final DateTime effectiveAt;
  final String? createdByUserId;
  final DateTime createdAt;
}
