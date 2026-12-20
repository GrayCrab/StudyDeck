import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:study_deck/data/backup.dart';
import 'package:study_deck/data/merge.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/store.dart';
import 'package:study_deck/data/expeditions.dart';
import 'package:study_deck/domain/session.dart';
import 'package:study_deck/domain/drop.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/domain/wallet.dart';
import 'package:study_deck/games/expedition/model.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  late Library a, b;
  int t = hour;
  Future<Library> make() async {
    final l = Library(LibraryDb(NativeDatabase.memory()), () => t);
    addTearDown(l.db.close);
    await l.init();
    return l;
  }

  Future<Package> send(Library l, {int version = 2}) async {
    final data = await snapshot(l);
    if (version == 1) {
      data.remove('game_events');
      data.remove('wave_results');
    }
    return unpack(pack(data, l.device, t, {}, version: version));
  }

  Future<bool> yes(String _, String left, String right) async => true;
  Future<void> merge(Library l, Package p) async =>
      commitPlan(l, await planImport(l, p, yes));
  Future<void> study(Library l, int start, int end) async => l.edit({
    'subject': l.subjects.single['id'],
    'parts': [
      {'id': uid(), 'start': start, 'end': end},
    ],
  });
  Purchase order(int n) =>
      Purchase(uid(), Kind.expedition, {'minutes': n, 'hero': 0, 'map': 0});
  setUp(() async {
    t = hour;
    a = await make();
    b = await make();
    await a.saveSubject({'name': '算法'});
    await study(a, 0, hour);
  });
  test('level drops survive resync, replay and backup', () async {
    t = 11 * hour;
    await study(a, hour, t);
    await a.preference('acmSolved', 101);
    expect(a.drops.map((d) => d.label), [
      '学习 Lv.2',
      '学习 Lv.3',
      'ACM Lv.2',
      'ACM Lv.3',
    ]);
    final gift = a.drops.last.order(a.device);
    await Future.wait([a.buy(gift), a.buy(gift)]);
    expect(a.events.single['cost'], 0);
    expect(a.wallet.balance, 660);
    await a.preference('acmSolved', 0);
    await a.init();
    expect(a.drops.length, 3);
    await a.preference('acmSolved', 101);
    expect(a.drops.length, 3);
    await expectLater(
      a.buy(LevelDrop('acm', 4).order(a.device)),
      throwsStateError,
    );
    await merge(b, await send(a));
    await b.preference('acmSolved', 101);
    expect(b.drops.length, 3);
    expect(b.events.single['id'], gift.id);
  });
  test('T09 T10 stable aliases and roundtrip', () async {
    await b.saveSubject({'name': '算法'});
    await study(b, 0, minute);
    final p = await send(a);
    await merge(b, p);
    await merge(b, p);
    await merge(a, await send(b));
    await merge(b, await send(a));
    expect(b.saved.total, hour);
    expect(a.saved.total, hour);
    expect(a.subjects.length, 1);
    expect(b.sessions.length, 2);
    expect(a.owned, b.owned);
  });
  test('T11 tombstones and divergent edits', () async {
    final old = await send(a);
    await merge(b, old);
    await a.edit({...a.sessions.single, 'note': 'A'});
    await b.edit({...b.sessions.single, 'note': 'B'});
    final plan = await planImport(b, await send(a), yes);
    expect(plan.conflicts, 1);
    await commitPlan(b, plan);
    expect(b.sessions.single['note'], 'A');
    expect(b.sessions.single['parents'], hasLength(2));
    await b.edit({...b.sessions.single, 'deleted': true});
    await merge(b, old);
    expect(b.saved.total, 0);
  });
  test('T12 invalid zip, path, transaction interrupted', () async {
    final archive = Archive()..addFile(ArchiveFile.string('../bad', 'x'));
    expect(
      () => unpack(Uint8List.fromList(ZipEncoder().encode(archive))),
      throwsFormatException,
    );
    final bytes = pack(await snapshot(a), a.device, t, {});
    bytes[40] ^= 255;
    expect(() => unpack(bytes), throwsA(anything));
    final plan = await planImport(b, await send(a), yes);
    await b.db.customStatement(
      "CREATE TRIGGER fail_insert BEFORE INSERT ON sessions BEGIN SELECT RAISE(ABORT,'interrupt'); END",
    );
    await expectLater(commitPlan(b, plan), throwsA(anything));
    expect(await b.db.rows('subjects'), isEmpty);
  });
  test('T13 excludes active and preview read-only', () async {
    await a.timer('running', id: a.subjects.single['id']);
    final p = await send(a);
    expect(p.data['sessions'], hasLength(1));
    await planImport(b, p, yes);
    expect(await b.db.rows('sessions'), isEmpty);
  });
  test('T23 double spend', () async {
    await merge(b, await send(a));
    await a.buy(order(40));
    await b.buy(order(50));
    await merge(a, await send(b));
    expect(a.wallet.debt, 30);
    t += 45 * minute;
    await study(a, hour, t);
    expect(a.wallet.balance, 15);
  });
  test('T24 permanent decoration', () async {
    await merge(b, await send(a));
    for (final l in [a, b]) {
      await l.buy(Purchase(uid(), Kind.decor, {'item': '纸莲灯'}));
    }
    await merge(a, await send(b));
    await merge(b, await send(a));
    expect(b.wallet.spent, 20);
  });
  test('T28 parallel wave union', () async {
    await a.buy(order(10));
    await merge(b, await send(a));
    t += 6 * minute;
    await b.settle();
    t += 4 * minute;
    await a.settle();
    await merge(b, await send(a));
    expect(b.waves, hasLength(10));
    expect(Report(b.waves).xp, 150);
    expect(Report(b.waves).iron, 19);
  });
  test('T31 v1 archive cannot clear purchases', () async {
    final old = await send(a, version: 1);
    await merge(b, old);
    await b.buy(order(15));
    await merge(b, old);
    await b.edit({...b.sessions.single, 'deleted': true});
    expect(b.wallet.debt, 15);
    expect(b.owned, contains('蓝尾鱼'));
  });
  test('T32 tampering', () async {
    await a.buy(order(10));
    final p = await send(a);
    await merge(b, p);
    p.data['game_events']!.single['cost'] = 12;
    await expectLater(merge(b, p), throwsFormatException);
    expect(b.wallet.spent, 10);
    final bad = await send(a);
    bad.data['wave_results']!.add(reward(a.events.single, 11));
    await expectLater(merge(b, bad), throwsFormatException);
    expect(b.waves, isEmpty);
  });
  test('schema v1 migration keeps subjects', () async {
    final dir = await Directory.systemTemp.createTemp('study_v1');
    final file = File('${dir.path}/old.sqlite');
    final raw = sqlite3.open(file.path);
    raw.execute(
      "CREATE TABLE subjects(id TEXT PRIMARY KEY,body TEXT); INSERT INTO subjects VALUES('a','{}'); PRAGMA user_version=1;",
    );
    raw.close();
    final db = LibraryDb(NativeDatabase(file));
    expect(await db.rows('subjects'), hasLength(1));
    expect(await db.rows('game_events'), isEmpty);
    await db.close();
    await dir.delete(recursive: true);
  });
}
