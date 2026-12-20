import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'dart:io';

import '../domain/time.dart';
import '../domain/session.dart';

class LibraryDb extends GeneratedDatabase {
  LibraryDb(super.executor);
  factory LibraryDb.open(File file) =>
      LibraryDb(NativeDatabase.createInBackground(file));
  @override
  int get schemaVersion => 2;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      for (final name in [
        'subjects',
        'sessions',
        'overrides',
        'revisions',
        'preferences',
        'collections',
        'milestone_receipts',
        'import_history',
      ]) {
        await customStatement(
          'CREATE TABLE $name(id TEXT PRIMARY KEY, body TEXT NOT NULL)',
        );
      }
      await customStatement(
        'CREATE TABLE segments(id TEXT PRIMARY KEY,session TEXT NOT NULL REFERENCES sessions(id),start INTEGER NOT NULL,end INTEGER)',
      );
      await customStatement('CREATE INDEX by_session ON segments(session)');
      await customStatement('CREATE INDEX by_time ON segments(start,end)');
      await customStatement(
        """CREATE INDEX by_subject ON sessions(json_extract(body,'\$.subject'))""",
      );
      await customStatement(
        """CREATE UNIQUE INDEX single_active ON sessions((1)) WHERE json_extract(body,'\$.state')!='done'""",
      );
      await games();
    },
    onUpgrade: (_, from, to) async {
      if (from != 1) throw StateError('无法识别旧数据库版本');
      await games();
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys=ON');
    },
  );
  Future<void> games() async {
    for (final name in ['game_events', 'wave_results']) {
      await customStatement(
        'CREATE TABLE IF NOT EXISTS $name(id TEXT PRIMARY KEY,body TEXT NOT NULL)',
      );
    }
  }

  Future<List<Json>> rows(String table) async => [
    for (final row in await customSelect('SELECT body FROM $table').get())
      jsonDecode(row.read<String>('body')) as Json,
  ];
  Future<void> put(String table, Json row) async {
    final id = row['id'];
    final immutable = [
      'game_events',
      'wave_results',
      'revisions',
    ].contains(table);
    await customStatement(
      'INSERT INTO $table(id,body) VALUES(?,?) ON CONFLICT(id) DO ${immutable ? 'NOTHING' : 'UPDATE SET body=excluded.body'}',
      [id, jsonEncode(row)],
    );
    if (['sessions', 'subjects', 'overrides'].contains(table) &&
        row['rev'] != null)
      await put('revisions', {'id': row['rev'], 'parents': row['parents']});
    if (table == 'sessions') {
      await customStatement('DELETE FROM segments WHERE session=?', [id]);
      for (final p in row['parts']) {
        await customStatement('INSERT INTO segments VALUES(?,?,?,?)', [
          p['id'],
          id,
          p['start'],
          p['end'],
        ]);
      }
    }
  }

  Future<void> pref(String id, dynamic value) =>
      put('preferences', {'id': id, 'value': value});
  Future<String> device() async {
    final rows = await this.rows('preferences');
    final id = rows.where((r) => r['id'] == 'device').firstOrNull?['value'];
    if (id != null) return id;
    final generated = uid();
    await pref('device', generated);
    return generated;
  }
}
