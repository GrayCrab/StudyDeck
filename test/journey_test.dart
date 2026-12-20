import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_deck/games/expedition/trials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/games/journey.dart';
import 'package:study_deck/games/expedition/sprint.dart';
import 'package:study_deck/games/aquarium/visitors.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  testWidgets('finish a real sprint, save the score and retry for free', (
    tester,
  ) async {
    final db = LibraryDb(NativeDatabase.memory());
    addTearDown(db.close);
    final l = Library(db, () => hour);
    await l.init();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: RunDialog(l, 0))));
    await tester.tap(find.text('开始冲刺'));
    await tester.pump();
    final track = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is Track,
    );
    final script = Sprint(0);
    int k = 0;
    for (int i = 0; i < 304; i++) {
      if (k < script.gates.length && script.gates[k].at - .55 <= i / 10) {
        final bounds = tester.getRect(track);
        await tester.tapAt(
          bounds.topLeft +
              Offset(
                bounds.width * (script.gates[k].gem + .5) / 3,
                bounds.height * .7,
              ),
        );
        k++;
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('冲刺完成'), findsOneWidget);
    expect(l.prefs['run0'], greaterThan(0));
    await tester.tap(find.text('再来一局'));
    await tester.pump();
    expect(find.textContaining('冲刺完成'), findsNothing);
    expect(l.events, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
  test('new layout every 25 settled minutes, stable for retries', () {
    expect(challenge(25 * minute - 1), 0);
    expect(challenge(25 * minute), 1);
    expect(refreshHint(49 * minute), '再学习 1 分钟更新挑战布局');
    List<int> gems(int id) =>
        Sprint(0, layout: id).gates.map((e) => e.gem).toList();
    expect(gems(1), gems(1));
    expect(gems(1), isNot(gems(0)));
  });
  test('visitors and courses use existing permanent unlocks', () {
    expect(gates, unlocks.keys.toList());
    for (final i in visitIds.skip(1)) {
      expect(available(i, gates[i] * minute - 1, {}), false);
      expect(available(i, gates[i] * minute, {}), true);
      expect(available(i, 0, {unlocks[gates[i]]!}), true);
    }
    expect(distance(1, minute * 10 - 1), '还差 1 分钟');
    expect(routes.map((i) => gates[i]), [0, 30, 180]);
  });
  test('photo aim, goal and personal best persist without purchases', () async {
    final db = LibraryDb(NativeDatabase.memory());
    addTearDown(db.close);
    final l = Library(db, () => hour);
    await l.init();
    expect(l.nextVisit, 1);
    expect([.1, .4, .7, 1.1].map(rating), [3, 2, 1, 0]);
    await l.preference('targetVisit', 4);
    await Future.wait([
      l.personalBest('photo0', 3),
      l.personalBest('photo0', 1),
      l.personalBest('run0', 80),
    ]);
    await l.refresh();
    expect(l.targetVisit, 4);
    expect(l.stars(0), 3);
    expect(l.photos, 1);
    expect(l.prefs['run0'], 80);
    expect(l.events, isEmpty);
    expect(l.waves, isEmpty);
  });
  for (int i = 0; i < 3; i++) {
    test('course $i reachable and frame-independent', () {
      final a = Sprint(i), b = Sprint(i);
      for (final gate in a.gates) {
        expect(gate.gem, isNot(gate.rock));
        a.move(gate.gem);
        a.tick(gate.at - a.time);
      }
      a.tick(3);
      expect(a.done, true);
      expect(a.crystals, a.gates.length);
      expect(a.hits, 0);
      for (int k = 0; k < 1000; k++) {
        b.tick(.034);
      }
      expect(b.score, (Sprint(i)..tick(30)).score);
      expect(b.done, true);
      expect(b.index, b.gates.length);
    });
  }
  test('shield absorbs one collision then resets', () {
    final r = Sprint(0);
    for (final gate in r.gates.take(5)) {
      r.move(gate.gem);
      r.tick(gate.at - r.time);
    }
    expect(r.shield, true);
    for (final gate in r.gates.skip(5).take(2)) {
      r.move(gate.rock);
      r.tick(gate.at - r.time);
    }
    expect(r.hits, 1);
    expect(r.shield, false);
    expect(r.combo, 0);
  });
}
