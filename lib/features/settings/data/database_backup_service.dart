import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';

class DatabaseBackupService {
  DatabaseBackupService(
    this._database, {
    Future<Directory> Function()? temporaryDirectoryProvider,
  }) : _temporaryDirectoryProvider =
           temporaryDirectoryProvider ?? getTemporaryDirectory;

  final AppDatabase _database;
  final Future<Directory> Function() _temporaryDirectoryProvider;

  Future<File> createBackupFile() async {
    final temporaryDirectory = await _temporaryDirectoryProvider();
    await temporaryDirectory.create(recursive: true);

    final backupFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}'
      'gestion_comercial_backup_${const Uuid().v4()}.sqlite',
    );

    try {
      // VACUUM INTO genera una instantánea SQLite coherente, incluso si
      // la base activa utiliza WAL. No se copia directamente el archivo vivo.
      await _database.customStatement(
        'VACUUM INTO ?',
        [backupFile.path],
      );

      await _validateBackup(backupFile);
      return backupFile;
    } catch (_) {
      try {
        if (await backupFile.exists()) {
          await backupFile.delete();
        }
      } catch (_) {
        // Conserva el error original; la limpieza no debe ocultarlo.
      }
      rethrow;
    }
  }

  Future<void> _validateBackup(File backupFile) async {
    if (!await backupFile.exists()) {
      throw StateError('SQLite no generó el archivo de respaldo.');
    }

    final fileSize = await backupFile.length();
    if (fileSize <= 0) {
      throw StateError('El archivo de respaldo está vacío.');
    }

    final backupDatabase = sqlite3.sqlite3.open(
      backupFile.path,
      mode: sqlite3.OpenMode.readOnly,
    );

    try {
      final integrityResult = backupDatabase.select('PRAGMA integrity_check');
      if (integrityResult.length != 1 ||
          integrityResult.single.values.first != 'ok') {
        throw StateError(
          'La comprobación de integridad del respaldo no fue satisfactoria.',
        );
      }

      final foreignKeyErrors = backupDatabase.select(
        'PRAGMA foreign_key_check',
      );
      if (foreignKeyErrors.isNotEmpty) {
        throw StateError(
          'El respaldo contiene referencias entre tablas inconsistentes.',
        );
      }

      final versionResult = backupDatabase.select('PRAGMA user_version');
      final backupSchemaVersion =
          versionResult.single['user_version'] as int;

      if (backupSchemaVersion != _database.schemaVersion) {
        throw StateError(
          'La versión del esquema del respaldo ($backupSchemaVersion) '
          'no coincide con la versión activa (${_database.schemaVersion}).',
        );
      }
    } finally {
      backupDatabase.close();
    }
  }
}
