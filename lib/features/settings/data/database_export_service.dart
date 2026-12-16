import 'dart:convert';


import '../../../core/database/app_database.dart';

class DatabaseExportService {
  DatabaseExportService(this._database);

  final AppDatabase _database;

  Future<String> createJsonExport() async {
    final snapshot = await _database.transaction(() async {
      final tables = <String, List<Map<String, Object?>>>{};

      for (final table in _database.allTables) {
        final tableName = table.actualTableName;

        final rows = await _database
            .customSelect('SELECT * FROM "$tableName"')
            .get();

        tables[tableName] = rows
            .map((row) => Map<String, Object?>.from(row.data))
            .toList(growable: false);
      }

      return <String, Object?>{
        'formatVersion': 1,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'schemaVersion': _database.schemaVersion,
        'tables': tables,
      };
    });

    return const JsonEncoder.withIndent('  ').convert(snapshot);
  }
}
