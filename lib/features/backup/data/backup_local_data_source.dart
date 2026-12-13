import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error/failures.dart';

class BackupLocalDataSource {
  final AppDatabase db;
  final Future<Directory> Function() directory;

  const BackupLocalDataSource({
    required this.db,
    this.directory = getTemporaryDirectory,
  });

  static const _header = 'SQLite format 3\u0000';
  static const _prefixes = ['oil_snapshot_', 'oil_restore_'];
  static const _addedIn = {
    'reminders': 2,
    'suppliers': 3,
    'supplier_invoices': 3,
    'supplier_payments': 3,
    'supplier_allocations': 3,
  };
  static const _remindersV2 = 'id,sale_id,remind_on,sent_at,cleared_by';
  static const _remindersFromV2 =
      'INSERT INTO main.reminders (id, sale_id, customer_id, plate, kind, '
      'changed_on, remind_on, sent_at, cleared_by, replaced_by) '
      "SELECT r.id, r.sale_id, s.customer_id, s.plate, 'engine', s.created_at, "
      'r.remind_on, r.sent_at, r.cleared_by, NULL '
      'FROM backup.reminders r JOIN backup.sales s ON s.id = r.sale_id';

  Stream<void> watchChanges() => Stream.fromFuture(
    db.customSelect('SELECT 1').get(),
  ).asyncExpand((_) => db.tableUpdates().map((_) {}));

  int get schemaVersion => db.schemaVersion;

  Future<File> snapshot() async {
    final file = await _fresh('oil_snapshot');
    await db.customStatement('VACUUM INTO ?', [file.path]);
    return file;
  }

  Future<File> scratchFile() => _fresh('oil_restore');

  Future<void> restore(File file) async {
    final header = await file
        .openRead(0, _header.length)
        .expand((chunk) => chunk)
        .toList();
    if (String.fromCharCodes(header) != _header) {
      throw const InvalidBackupFailure('The file is not an SQLite database.');
    }
    await db.customStatement('ATTACH DATABASE ? AS backup', [file.path]);
    try {
      final (copied, version) = await _check();
      await db.transaction(() async {
        await db.customStatement('PRAGMA defer_foreign_keys = ON');
        for (final table in db.allTables.toList().reversed) {
          await db.customStatement('DELETE FROM main.${table.actualTableName}');
        }
        for (final name in copied) {
          await db.customStatement(
            _fromV2(version, name)
                ? _remindersFromV2
                : 'INSERT INTO main.$name SELECT * FROM backup.$name',
          );
        }
        if (version == 2) {
          await db.dateReminderChanges();
          await db.kindReminders();
        }
        await db.customStatement(
          'UPDATE main.sqlite_sequence SET seq = max(seq, coalesce('
          '(SELECT b.seq FROM backup.sqlite_sequence b '
          'WHERE b.name = sqlite_sequence.name), 0))',
        );
      });
    } finally {
      await db.customStatement('DETACH DATABASE backup');
    }
    db.markTablesUpdated(db.allTables);
  }

  bool _fromV2(int version, String name) => version == 2 && name == 'reminders';

  Future<void> discard(File file) async {
    if (await file.exists()) await file.delete();
  }

  Future<(List<String>, int)> _check() async {
    final version = (await _pragma(
      'user_version',
    )).single.read<int>('user_version');
    if (version < 1 || version > db.schemaVersion) {
      throw const IncompatibleBackupFailure('The copy has another version.');
    }
    final integrity = await _pragma('quick_check');
    if (integrity.any((row) => row.read<String>('quick_check') != 'ok')) {
      throw const InvalidBackupFailure('The copy is damaged.');
    }
    if ((await _pragma('foreign_key_check')).isNotEmpty) {
      throw const InvalidBackupFailure('The copy has orphan rows.');
    }
    final copied = <String>[];
    for (final table in db.allTables) {
      final name = table.actualTableName;
      final columns = await _columns(name, 'backup');
      if (columns.isEmpty && version < (_addedIn[name] ?? 0)) continue;
      final known = _fromV2(version, name) && columns == _remindersV2;
      if (!known && columns != await _columns(name, 'main')) {
        throw const InvalidBackupFailure('The copy has other columns.');
      }
      copied.add(name);
    }
    final settings = await db
        .customSelect('SELECT count(*) AS total FROM backup.settings')
        .getSingle();
    if (settings.read<int>('total') != 1) {
      throw const InvalidBackupFailure('The copy lacks its one settings row.');
    }
    return (copied, version);
  }

  Future<List<QueryRow>> _pragma(String name) =>
      db.customSelect('PRAGMA backup.$name').get();

  Future<String> _columns(String table, String schema) async {
    final rows = await db
        .customSelect(
          'SELECT name FROM pragma_table_info(?, ?) ORDER BY cid',
          variables: [Variable.withString(table), Variable.withString(schema)],
        )
        .get();
    return rows.map((row) => row.read<String>('name')).join(',');
  }

  Future<File> _fresh(String prefix) async {
    final folder = await directory();
    await for (final entry in folder.list()) {
      final name = entry.uri.pathSegments.last;
      if (entry is File && _prefixes.any(name.startsWith)) {
        await entry.delete();
      }
    }
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return File('${folder.path}/${prefix}_$stamp.sqlite');
  }
}
