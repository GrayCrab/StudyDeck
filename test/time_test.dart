import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/domain/session.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart';

void main() {
  tz.initializeTimeZones();
  Span p(String id, int a, int b, [String s = 'A']) =>
      Span(id, s, id, a * minute, b * minute);
  test('T03 union', () {
    expect(
      sweep([
        p('a', 0, 120),
        p('b', 60, 180),
        p('c', 360, 480),
        p('d', 390, 420),
      ]).total,
      300 * minute,
    );
  });
  test('T04 T05 T14 attribution', () {
    final a = p('a', 0, 180), b = p('b', 60, 120, 'B');
    expect(sweep([a, b]).subjects, {'A': 120 * minute, 'B': hour});
    expect(sweep([a, b], [p('c', 75, 105)]).subjects, {
      'A': 150 * minute,
      'B': 30 * minute,
    });
    expect(sweep([b, a]).subjects['A'], 120 * minute);
    expect(sweep([a]).subjects['A'], 180 * minute);
  });
  test('T06 stable ties and millisecond edges', () {
    final a = [
      const Span('a', 'A', 'a', 0, 333),
      const Span('b', 'B', 'b', 0, 500),
      const Span('c', 'C', 'c', 500, 501),
    ];
    expect(sweep(a.reversed).subjects, {'A': 333, 'B': 167, 'C': 1});
    final random = Random(5);
    for (int n = 0; n < 200; n++) {
      final list = [
        for (int i = 0; i < 30; i++)
          Span(
            '$i',
            '${i % 4}',
            '$i',
            random.nextInt(60) * 1000,
            random.nextInt(80) * 1000,
          ),
      ];
      final expected = <String, int>{};
      for (int i = 0; i < 80000; i += 1000) {
        final matches = list.where((p) => p.start <= i && i < p.end).toList()
          ..sort(priority);
        if (matches.isNotEmpty)
          expected.update(
            matches.first.subject,
            (v) => v + 1000,
            ifAbsent: () => 1000,
          );
      }
      expect(sweep(list..shuffle(random)).subjects, expected);
    }
  });
  test('T07 T08 local dates', () {
    final z = getLocation('Asia/Shanghai');
    final now = TZDateTime(z, 2026, 12, 18, 12).millisecondsSinceEpoch;
    final t = midnight(z, now);
    final totals = sweep([
      Span('a', 'A', 'a', t - 20 * minute, t + 20 * minute),
    ]);
    expect(totals.window(t, now), 20 * minute);
    expect(totals.window(0, t), 20 * minute);
    final start = TZDateTime(z, 2026, 12, 4, 23, 50).millisecondsSinceEpoch;
    expect(
      sweep([
        Span('b', 'A', 'b', start, start + 20 * minute),
      ]).window(midnight(z, now, -13), now),
      10 * minute,
    );
  });
  late Library l;
  late int now;
  late String id;
  group('SQLite', () {
    setUp(() async {
      now = hour * 1000;
      l = Library(LibraryDb(NativeDatabase.memory()), () => now);
      await l.init();
      await l.saveSubject({'name': '算法'});
      id = l.subjects.first['id'];
    });
    tearDown(() async {
      await l.db.close();
    });
    test('T01 pause and duplicate actions', () async {
      await Future.wait([
        l.timer('running', id: id),
        l.timer('running', id: id),
      ]);
      now += 20 * minute;
      await l.timer('paused');
      now += 15 * minute;
      await l.timer('running', id: id);
      now += 25 * minute;
      await l.timer('done');
      await l.timer('done');
      expect(l.sessions.single['parts'], hasLength(2));
      expect(l.saved.total, 45 * minute);
    });
    test('T15 threshold receipt', () async {
      await l.edit({
        'subject': id,
        'parts': [
          {'id': uid(), 'start': now - 99 * hour - 48 * minute, 'end': now},
        ],
      });
      await l.timer('running', id: id);
      now += 18 * minute;
      await l.timer('done');
      expect(duration(l.saved.total), '100.1 小时');
      expect(l.news, ['达成 100 小时']);
      await l.edit(l.sessions.first);
      expect(l.news, isEmpty);
    });
    test('T16 frozen growth', () async {
      await l.timer('running', id: id);
      now += 9 * minute;
      await l.timer('paused');
      now += 20 * minute;
      expect(l.saved.total, 0);
      await l.timer('running', id: id);
      now += minute;
      await l.timer('done');
      expect(l.owned, contains('银色小鱼'));
      expect(l.saved.total, 10 * minute);
    });
    test('T17 net growth', () async {
      for (final range in [(60, 20), (30, 0)]) {
        await l.edit({
          'subject': id,
          'parts': [
            {
              'id': uid(),
              'start': now - range.$1 * minute,
              'end': now - range.$2 * minute,
            },
          ],
        });
      }
      expect(l.saved.total, hour);
      expect(l.owned.where((v) => v == '蓝尾鱼'), hasLength(1));
    });
    test('switch, archive guard and rollback', () async {
      await l.saveSubject({'name': '英语'});
      await l.timer('running', id: id);
      await expectLater(
        l.saveSubject({...l.subject(id), 'archived': true}),
        throwsStateError,
      );
      now += minute;
      await l.timer(
        'running',
        id: l.subjects.last['id'],
        expected: l.active!['id'],
      );
      expect(l.saved.total, minute);
      expect(l.sessions, hasLength(2));
    });
  });
}
