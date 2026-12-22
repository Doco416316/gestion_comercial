import '../../../../core/database/app_database.dart' as db;
import '../../../../core/domain/entities/currency.dart';

abstract final class CurrencyMapper {
  static Currency fromDrift(db.Currency row) {
    return Currency(
      code: row.code,
      name: row.name,
      symbol: row.symbol,
      decimalDigits: row.decimalDigits,
      isActive: row.isActive,
      isBase: row.isBase,
      createdAt: row.createdAt,
    );
  }
}
