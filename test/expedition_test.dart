import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/data/store.dart';
import 'package:study_deck/data/expeditions.dart';
import 'package:study_deck/domain/session.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/domain/wallet.dart';
import 'package:study_deck/games/expedition/model.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  test('dispatch forecast matches settlement for all supported lengths', () {
    final order = {
      'id': 'forecast',
      'payload': {'seed': 4, 'map': 0, 'hero': 0},
    };
    final waves = <Json>[];
    for (int n = 1; n <= 240; n++) {
      waves.add(reward(order, n));
      final actual = Report(waves), plan = ExpeditionPlan(n);
      expect(plan.xp, actual.xp);
      expect(plan.iron, actual.iron);
      expect(plan.bosses, actual.bosses);
      expect(plan.bosses, lessThanOrEqualTo(actual.drops.length));
    }
  });
  test('T28 T29 T30 deterministic offline and pause', () async {
    int t = hour;
    final db = LibraryDb(NativeDatabase.memory());
    addTearDown(db.close);
    var l = Library(db, () => t);
    await l.init();
    await l.saveSubject({'name': 'A'});
    final id = l.subjects.single['id'];
    await l.edit({
      'subject': id,
      'parts': [
        {'id': uid(), 'start': 0, 'end': hour},
      ],
    });
    final e = await l.buy(
      Purchase(uid(), Kind.expedition, {'minutes': 10, 'hero': 0, 'map': 0}),
    );
    await l.timer('running', id: id);
    await l.timer('paused');
    t += 3 * minute;
    await l.settle();
    expect(l.waves.length, 3);
    t += 20 * minute;
    l = Library(db, () => t);
    await l.init();
    await l.settle();
    await l.settle();
    expect(l.wallet.balance, 50);
    expect(l.waves.length, 10);
    final r = Report(l.waves);
    expect(r.xp, 150);
    expect(r.iron, 19);
    expect(r.drops, isNotEmpty);
    expect(l.waves.last, reward(e, 10));
    t -= 20 * minute;
    await l.settle();
    expect(l.waves.length, 10);
  });
}
