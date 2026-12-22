import '../../../../core/database/app_database.dart' as db;
import '../../domain/entities/currency.dart' as domain;

/// Convierte filas de monedas de Drift en entidades de dominio.
abstract final class CurrencyMapper {
  static domain.Currency fromDrift(db.Currency row) {
    return domain.Currency(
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
