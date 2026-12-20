import 'package:study_deck/data/season_style.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/missions.dart';
import 'package:study_deck/data/store.dart';
import 'package:study_deck/domain/oj.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/domain/session.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  late int t;
  late Library l;
  setUp(() async {
    t = DateTime.utc(2026, 12, 31, 12).millisecondsSinceEpoch;
    l = Library(LibraryDb(NativeDatabase.memory()), () => t);
    addTearDown(l.db.close);
    await l.init();
    await l.saveSubject({'name': '算法'});
  });
  Future<void> study(int start, int end) => l.edit({
    'subject': l.subjects.single['id'],
    'parts': [
      {'id': uid(), 'start': start, 'end': end},
    ],
  });
  test(
    'claims are serial, difficulty independent, pass drops survive rollover',
    () async {
      await study(t - 9 * hour, t);
      final b = l.missions;
      expect(b.daily.first.ready, true);
      final first = l.claimMission(b.daily.first, b.season);
      await expectLater(
        l.claimMission(b.daily.first, b.season),
        throwsStateError,
      );
      await first;
      await l.difficulty(false, 2);
      expect(l.missions.daily.first.received, 20);
      expect(l.missions.weekly.first.target, 480);
      await l.claimMission(b.weekly.first, b.season);
      expect(l.missions.xp, 100);
      expect(l.missions.tier, 1);
      await l.equip(SeasonStyle(b.season, 1));
      await expectLater(l.equip(SeasonStyle(b.season, 2)), throwsStateError);
      await l.init();
      final gift = l.drops.singleWhere((e) => e.track == 'pass-2026-12');
      t += 24 * hour;
      expect(l.missions.xp, 0);
      expect(l.equipped(Slot.frame)?.season, b.season);
      expect(l.wardrobeSeasons, contains(b.season));
      await l.equip(SeasonStyle(b.season, 1), reset: true);
      expect(l.equipped(Slot.frame), isNull);
      expect(l.missions.daily.first.received, isNull);
      expect(l.missions.weekly.first.received, 80);
      await expectLater(
        l.claimMission(b.daily.last, b.season),
        throwsStateError,
      );
      await l.buy(gift.order(l.device));
      expect(l.wallet.spent, 0);
      expect(l.drops.any((e) => e.id == gift.id), false);
      t += 3 * 24 * hour;
      expect(l.missions.weekly.first.received, isNull);
    },
  );
  test('midnight split, deduplication and timed first AC', () async {
    final start = midnight(l.zone, t);
    await study(start - 30 * minute, start + 20 * minute);
    await study(start, start + 10 * minute);
    await l.syncMissions(
      Training([], [
        for (final (i, ms) in [start - 1, start, t, t + 1, null].indexed)
          Submission(0, '$i', 'test', 'AC', ms, ''),
      ], []),
    );
    final b = l.missions;
    expect(b.daily.first.value, 20);
    expect(b.daily.last.value, 2);
    expect(b.weekly.first.value, 50);
    expect(b.weekly[1].value, 2);
    expect(b.weekly.last.value, 3);
    await l.difficulty(false, 0);
    expect(l.missions.daily.first.ready, true);
    await expectLater(
      l.claimMission(b.daily.first, b.season),
      throwsStateError,
    );
  });
}
