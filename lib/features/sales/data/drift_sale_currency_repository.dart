import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' as db;
import '../domain/entities/currency.dart';
import '../domain/repositories/sale_currency_repository.dart';
import 'mappers/currency_mapper.dart';

final class DriftSaleCurrencyRepository implements SaleCurrencyRepository {
  DriftSaleCurrencyRepository(this._database);

  final db.AppDatabase _database;

  @override
  Stream<List<Currency>> watchActiveCurrencies() {
    return (_database.select(_database.currencies)
          ..where((row) => row.isActive.equals(true))
          ..orderBy([(row) => OrderingTerm.asc(row.code)]))
        .watch()
        .map(
          (rows) => rows.map(CurrencyMapper.fromDrift).toList(growable: false),
        );
  }
}
