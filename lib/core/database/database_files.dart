import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:smart_khata/core/database/app_database.dart';

/// The SQLite files of the on-device database.
///
/// Used only by "Reset app data" (ADR-022). Records are removed by deleting
/// the files, never by SQL `DELETE`: the append-only triggers that protect
/// financial rows stay exactly as they are (rule 2).
abstract final class DatabaseFiles {
  /// SQLite main file plus its write-ahead log, shared memory and rollback
  /// journal, as created by `drift_flutter` (`<name>.sqlite`).
  static List<String> namesFor(String baseName) => [
    for (final suffix in const ['', '-wal', '-shm', '-journal'])
      '$baseName.sqlite$suffix',
  ];

  /// Main SQLite file path inside [directory].
  static File mainFile(
    Directory directory, {
    String baseName = AppDatabase.fileName,
  }) => File(p.join(directory.path, '$baseName.sqlite'));

  /// Closes [database] and deletes its files from [directory].
  ///
  /// After this returns, [database] must not be used again; the app is
  /// restarted with a fresh, empty database.
  static Future<void> closeAndDelete(
    AppDatabase database,
    Directory directory, {
    String baseName = AppDatabase.fileName,
  }) async {
    await database.close();
    for (final name in namesFor(baseName)) {
      final file = File(p.join(directory.path, name));
      if (file.existsSync()) await file.delete();
    }
  }

  /// Closes [database], clears any stale WAL/SHM sidecars, and atomically
  /// replaces the main SQLite file with [verifiedSnapshot].
  ///
  /// Callers must have already verified [verifiedSnapshot] (SQLite quick_check
  /// and `user_version == schemaVersion`) before invoking this method.
  static Future<void> closeAndReplace(
    AppDatabase database,
    Directory directory,
    File verifiedSnapshot, {
    String baseName = AppDatabase.fileName,
  }) async {
    await database.close();
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File(p.join(directory.path, '$baseName.sqlite$suffix'));
      if (sidecar.existsSync()) await sidecar.delete();
    }
    final target = mainFile(directory, baseName: baseName);
    final tempTarget = File('${target.path}.incoming');
    final rollbackBackup = File('${target.path}.rollback');
    if (tempTarget.existsSync()) await tempTarget.delete();
    if (rollbackBackup.existsSync()) await rollbackBackup.delete();

    await verifiedSnapshot.copy(tempTarget.path);
    var movedOriginal = false;
    try {
      if (target.existsSync()) {
        await target.rename(rollbackBackup.path);
        movedOriginal = true;
      }
      await tempTarget.rename(target.path);
      if (rollbackBackup.existsSync()) {
        await rollbackBackup.delete();
      }
    } catch (_) {
      if (movedOriginal &&
          rollbackBackup.existsSync() &&
          !target.existsSync()) {
        await rollbackBackup.rename(target.path);
      }
      if (tempTarget.existsSync()) await tempTarget.delete();
      rethrow;
    }
  }
}
