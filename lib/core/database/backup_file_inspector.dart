import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:smart_khata/core/database/app_database.dart';

/// Raw inspection output of a candidate `.skbak` SQLite snapshot file.
final class InspectedBackupFile {
  const InspectedBackupFile({
    required this.shopName,
    required this.schemaVersion,
    required this.parties,
    required this.transactions,
    required this.expenses,
    required this.dailyClosings,
  });

  final String shopName;
  final int schemaVersion;
  final int parties;
  final int transactions;
  final int expenses;
  final int dailyClosings;
}

/// Validates an external SQLite snapshot before it can replace the live
/// on-device database. All SQL stays inside `lib/core/database/` (Rule 8).
abstract final class BackupFileInspector {
  static const List<int> _sqliteMagic = [
    0x53,
    0x51,
    0x4C,
    0x69,
    0x74,
    0x65,
    0x20,
    0x66,
    0x6F,
    0x72,
    0x6D,
    0x61,
    0x74,
    0x20,
    0x33,
    0x00,
  ];

  /// Returns `true` when [bytes] begins with the standard 16-byte SQLite header.
  static bool hasSqliteHeader(List<int> bytes) {
    if (bytes.length < _sqliteMagic.length) return false;
    for (var i = 0; i < _sqliteMagic.length; i++) {
      if (bytes[i] != _sqliteMagic[i]) return false;
    }
    return true;
  }

  /// Opens [file] as an isolated temporary SQLite database, verifies
  /// `PRAGMA quick_check`, `user_version`, required tables, and shop row.
  ///
  /// Throws [FormatException] when the file is corrupt, incompatible, or not a
  /// Smart Khata database.
  static Future<InspectedBackupFile> inspect(File file) async {
    if (!file.existsSync()) {
      throw const FormatException('backup_file_missing');
    }
    final raf = await file.open();
    late final List<int> head;
    try {
      head = await raf.read(16);
    } finally {
      await raf.close();
    }
    if (!hasSqliteHeader(head)) {
      throw const FormatException('backup_not_sqlite');
    }

    final tempDb = _RawInspectorDb(NativeDatabase(file));
    try {
      final quickRow = await tempDb
          .customSelect('PRAGMA quick_check')
          .getSingle();
      final quickStatus = quickRow.data.values.first?.toString().toLowerCase();
      if (quickStatus != 'ok') {
        throw const FormatException('backup_corrupt');
      }

      final verRow = await tempDb
          .customSelect('PRAGMA user_version')
          .getSingle();
      final userVersion = (verRow.data.values.first as num?)?.toInt() ?? 0;
      if (userVersion != 1) {
        throw const FormatException('backup_unsupported_version');
      }

      final tables = await tempDb
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name IN ('shops','parties','financial_transactions')",
          )
          .get();
      if (tables.length < 3) {
        throw const FormatException('backup_missing_tables');
      }

      final shopRows = await tempDb
          .customSelect('SELECT name FROM shops LIMIT 1')
          .get();
      if (shopRows.isEmpty) {
        throw const FormatException('backup_empty_shop');
      }
      final shopName = shopRows.first.read<String>('name').trim();
      if (shopName.isEmpty) {
        throw const FormatException('backup_empty_shop');
      }

      final countRow = await tempDb.customSelect(
        '''
SELECT
  (SELECT COUNT(*) FROM parties WHERE status = 'active') AS parties,
  (SELECT COUNT(*) FROM financial_transactions) AS transactions,
  (SELECT COUNT(*) FROM expenses) AS expenses,
  (SELECT COUNT(*) FROM daily_closings) AS closings
''',
      ).getSingle();

      return InspectedBackupFile(
        shopName: shopName,
        schemaVersion: userVersion,
        parties: countRow.read<int>('parties'),
        transactions: countRow.read<int>('transactions'),
        expenses: countRow.read<int>('expenses'),
        dailyClosings: countRow.read<int>('closings'),
      );
    } finally {
      await tempDb.close();
    }
  }
}

/// Minimal Drift connection used solely for read-only inspection of a staged
/// backup file without invoking [AppDatabase]'s migration hooks.
final class _RawInspectorDb extends GeneratedDatabase {
  _RawInspectorDb(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {},
    onUpgrade: (_, _, _) async {},
  );
}
