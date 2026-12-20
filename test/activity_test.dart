import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/domain/activity.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as data;

void main() {
  data.initializeTimeZones();
  test('local new year, overlap and paused fragments', () {
    final zone = tz.getLocation('Asia/Shanghai');
    final t = tz.TZDateTime(zone, 2026).millisecondsSinceEpoch;
    final totals = sweep([
      Span('a', 'math', 'one', t - hour, t + hour),
      Span('b', 'math', 'one', t + hour * 2, t + hour * 3),
      Span('c', 'code', 'two', t + minute, t + minute * 2),
    ]);
    final rows = activities(totals, zone);
    expect(rows.length, 3);
    expect(rows.first.ms, 2 * hour - minute);
    expect(rows.last.date, DateTime.utc(2025, 12, 31));
    expect(rows.fold<int>(0, (n, r) => n + r.ms), totals.total);
  });
  test('daylight saving days and levels', () {
    final zone = tz.getLocation('America/New_York');
    final start = tz.TZDateTime(zone, 2025, 3, 9).millisecondsSinceEpoch;
    final end = tz.TZDateTime(zone, 2025, 3, 11).millisecondsSinceEpoch;
    expect(
      activities(
        sweep([Span('id', 'A', 's', start, end)]),
        zone,
      ).map((r) => r.ms),
      [24 * hour, 23 * hour],
    );
    expect(studyLevel(5 * hour - 1), 1);
    expect(studyLevel(5 * hour), 2);
  });
}
