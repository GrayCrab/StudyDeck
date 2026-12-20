import 'dart:math';
import 'package:timezone/timezone.dart' as tz;
import 'time.dart';
import 'activity.dart';

const difficulties = ['轻松', '标准', '挑战'];
const passStep = 100, passLimit = 10;

class Mission {
  final String key, name, unit;
  final int value, target, xp;
  final int? received;
  Mission(
    this.key,
    this.name,
    this.unit,
    this.value,
    this.target,
    this.xp,
    this.received,
  );
  bool get ready => received == null && value >= target;
}

class Missions {
  final List<Mission> daily = [], weekly = [];
  late final String season, week, day;
  late final int xp;
  int get tier => min(passLimit, xp ~/ passStep);
  int get available => [...daily, ...weekly].where((m) => m.ready).length;
  Missions(Totals saved, tz.Location zone, int now, Json prefs) {
    final date = calendarKey(zone, now);
    day = date.toIso8601String().substring(0, 10);
    season = day.substring(0, 7);
    week = date
        .subtract(Duration(days: date.weekday - 1))
        .toIso8601String()
        .substring(0, 10);
    xp = prefs['xp.$season'] ?? 0;
    final starts = [
      for (int i = 1 - date.weekday; i <= 1; i++) midnight(zone, now, i),
    ];
    int weekMs = 0, days = 0;
    for (int i = 0; i < starts.length - 1; i++) {
      final ms = saved.window(starts[i], min(now, starts[i + 1]));
      weekMs += ms;
      if (ms >= 10 * minute) days++;
    }
    final today = starts[starts.length - 2];
    final sessions = <String, int>{};
    for (final part in saved.parts) {
      final n = part.inside(today, now);
      if (n > 0) sessions.update(part.session, (v) => v + n, ifAbsent: () => n);
    }
    final ac = List<int>.from(
      prefs['missionAC'] ?? [],
    ).where((ms) => ms <= now);
    for (final weeklyMode in [false, true]) {
      final group = weeklyMode ? 'week' : 'day';
      final int d = prefs['difficulty.$group'] ?? 1;
      final period = weeklyMode ? week : day;
      void add(
        String id,
        String name,
        String unit,
        int value,
        List<int> goals,
        int reward,
      ) {
        final key = 'claim.$group.$period.$id';
        (weeklyMode ? weekly : daily).add(
          Mission(
            key,
            name,
            unit,
            value,
            goals[d],
            reward * (d + 1),
            prefs[key],
          ),
        );
      }

      if (weeklyMode) {
        add('time', '本周累计学习', '分钟', weekMs ~/ minute, [180, 480, 1200], 40);
        add('days', '每天学满 10 分钟', '天', days, [3, 5, 7], 30);
        add('ac', '本周首次 AC', '题', ac.where((ms) => ms >= starts.first).length, [
          3,
          10,
          25,
        ], 30);
      } else {
        add('time', '今日累计学习', '分钟', saved.window(today, now) ~/ minute, [
          20,
          60,
          120,
        ], 10);
        add(
          'session',
          '单次学习',
          '分钟',
          sessions.values.fold<int>(0, max) ~/ minute,
          [10, 25, 50],
          10,
        );
        add('ac', '今日首次 AC', '题', ac.where((ms) => ms >= today).length, [
          1,
          3,
          6,
        ], 10);
      }
    }
  }
}
