import 'library.dart';
import '../domain/missions.dart';
import '../domain/oj.dart';

extension MissionStore on Library {
  Missions get missions => Missions(saved, zone, now(), prefs);
  Future<void> difficulty(bool weekly, int index) {
    RangeError.checkValidIndex(index, difficulties);
    return preference('difficulty.${weekly ? 'week' : 'day'}', index);
  }

  Future<void> syncMissions(Training data) => write(() async {
    await db.pref(
      'missionAC',
      data.solved.map((s) => s.ms).whereType<int>().toList(),
    );
    await recordLevel('acm', acLevel(data.solved.length));
    await db.pref('acmSolved', data.solved.length);
  });
  Future<void> claimMission(Mission selected, String season) => write(() async {
    final current = missions;
    final match = [
      ...current.daily,
      ...current.weekly,
    ].where((m) => m.key == selected.key).firstOrNull;
    if (match == null ||
        season != current.season ||
        match.xp != selected.xp ||
        !match.ready) {
      throw StateError('任务已更新或已领取，请查看最新进度');
    }
    final xp = current.xp + match.xp;
    await db.pref(match.key, match.xp);
    await db.pref('xp.$season', xp);
    await recordLevel('pass-$season', 1 + (xp ~/ passStep).clamp(0, passLimit));
  });
}
