import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/domain/session.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  test('zero duration and backward device time', () {
    final s = begin('A', 'local', 500);
    final paused = transition(s, 'paused', 400);
    expect(paused['suspect'], isTrue);
    expect(paused['parts'], isEmpty);
    final running = transition(paused, 'running', 600);
    final done = transition(running, 'done', 700);
    expect(sweep(fragments([done], 800)).total, 100);
    expect(transition(done, 'done', 900), same(done));
  });
  test('same session overlaps and future dates rejected', () {
    expect(
      () => validateParts([
        {'start': 50, 'end': 100},
        {'start': 60, 'end': 200},
      ], 300),
      throwsStateError,
    );
    expect(
      () => validateParts([
        {'start': 50, 'end': 100},
      ], 80),
      throwsStateError,
    );
  });
  test('archived totals, case folding, collision on restore', () async {
    final db = LibraryDb(NativeDatabase.memory());
    addTearDown(db.close);
    final l = Library(db, () => 10000);
    await l.init();
    await l.saveSubject({'name': '  Dart  '});
    final s = l.subjects.single;
    expect(s['name'], 'Dart');
    await expectLater(l.saveSubject({'name': 'dART'}), throwsStateError);
    await l.edit({
      'subject': s['id'],
      'parts': [
        {'id': uid(), 'start': 1, 'end': 5000},
      ],
    });
    await l.saveSubject({...s, 'archived': true});
    await l.saveSubject({'name': 'dart'});
    await expectLater(
      l.saveSubject({...s, 'archived': false}),
      throwsStateError,
    );
    expect(l.saved.total, 4999);
  });
  test('rollback failed session update preserves both tables', () async {
    final db = LibraryDb(NativeDatabase.memory());
    addTearDown(db.close);
    final l = Library(db, () => 10000);
    await l.init();
    await l.saveSubject({'name': 'A'});
    final p = {'id': uid(), 'start': 100, 'end': 200};
    await l.edit({
      'subject': l.subjects.single['id'],
      'parts': [p],
    });
    await expectLater(
      l.edit({
        'subject': l.subjects.single['id'],
        'parts': [p],
      }),
      throwsA(anything),
    );
    expect(await db.rows('sessions'), hasLength(1));
    expect(await db.customSelect('select * from segments').get(), hasLength(1));
  });
  test(
    'override removal restores source even after overlapping deletion',
    () async {
      final db = LibraryDb(NativeDatabase.memory());
      addTearDown(db.close);
      final l = Library(db, () => 5 * hour);
      await l.init();
      await l.saveSubject({'name': 'A'});
      await l.saveSubject({'name': 'B'});
      final a = l.subjects.first['id'], b = l.subjects.last['id'];
      await l.edit({
        'subject': a,
        'parts': [
          {'id': uid(), 'start': 0, 'end': 3 * hour},
        ],
      });
      await l.edit({
        'subject': b,
        'parts': [
          {'id': uid(), 'start': hour, 'end': 2 * hour},
        ],
      });
      await l.assign({'subject': a, 'start': 75 * minute, 'end': 105 * minute});
      expect(l.saved.subjects[a], 150 * minute);
      await l.assign({...l.rules.single, 'deleted': true});
      expect(l.saved.subjects[a], 120 * minute);
      await l.edit({...l.sessions.last, 'deleted': true});
      expect(l.saved.subjects[a], 180 * minute);
      expect(l.sessions, hasLength(2));
    },
  );
}
