import 'package:decimal/decimal.dart';

import '../../../../core/database/app_database.dart' as db;
import '../../../../core/domain/entities/exchange_rate.dart';

abstract final class ExchangeRateMapper {
  static ExchangeRate fromDrift(db.ExchangeRate row) {
    return ExchangeRate(
      id: row.id,
      currencyCode: row.currencyCode,
      rateToBase: Decimal.parse(row.rateToBase),
      effectiveAt: row.effectiveAt,
      createdByUserId: row.createdByUserId,
      createdAt: row.createdAt,
    );
  }
}
