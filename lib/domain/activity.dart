import 'dart:math';
import 'package:timezone/timezone.dart' as tz;
import 'time.dart';

const levelStep = 5 * hour;
int studyLevel(int ms) => 1 + ms ~/ levelStep;

// UTC calendar keys are labels only. Split actual elapsed time at local midnight.
DateTime calendarKey(tz.Location zone, int ms) {
  final d = tz.TZDateTime.fromMillisecondsSinceEpoch(zone, ms);
  return DateTime.utc(d.year, d.month, d.day);
}

class Activity {
  final DateTime date;
  final String subject, session;
  final int start;
  int end, ms = 0;
  Activity(this.date, this.subject, this.session, this.start) : end = start;
}

List<Activity> activities(Totals saved, tz.Location zone) {
  final rows = <(DateTime, String, String), Activity>{};
  for (final p in saved.parts) {
    var a = p.start;
    while (a < p.end) {
      final date = calendarKey(zone, a);
      final next = tz.TZDateTime(
        zone,
        date.year,
        date.month,
        date.day + 1,
      ).millisecondsSinceEpoch;
      final b = min(next, p.end);
      if (b <= a) throw StateError('无效的当地日界线');
      final row = rows.putIfAbsent((
        date,
        p.subject,
        p.session,
      ), () => Activity(date, p.subject, p.session, a));
      row.ms += b - a;
      row.end = b;
      a = b;
    }
  }
  return rows.values.toList()..sort((a, b) => b.end.compareTo(a.end));
}
