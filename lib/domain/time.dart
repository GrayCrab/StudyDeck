import 'dart:collection';
import 'dart:math';

import 'package:timezone/timezone.dart' as tz;

typedef Json = Map<String, dynamic>;
const minute = 60000, hour = 60 * minute;
const milestones = [1, 10, 25, 50, 100, 200, 500, 1000, 2000, 5000, 10000];
const unlocks = {
  0: '橙色小鱼',
  10: '银色小鱼',
  30: '石景和新水草',
  60: '蓝尾鱼',
  180: '荷叶水景',
  600: '星斑鱼',
  1500: '月夜主题',
  3000: '金尾锦鲤',
};
String two(int n) => n.toString().padLeft(2, '0');
String clock(int ms) =>
    '${two(ms ~/ hour)}:${two(ms ~/ minute % 60)}:${two(ms ~/ 1000 % 60)}';
String duration(int ms) => ms < hour
    ? '${ms ~/ minute} 分 ${ms ~/ 1000 % 60} 秒'
    : '${ms ~/ 360000 / 10} 小时';
int midnight(tz.Location zone, int ms, [int days = 0]) {
  final d = tz.TZDateTime.fromMillisecondsSinceEpoch(zone, ms);
  return tz.TZDateTime(
    zone,
    d.year,
    d.month,
    d.day + days,
  ).millisecondsSinceEpoch;
}

class StudyClock {
  int _anchor = DateTime.now().millisecondsSinceEpoch;
  final watch = Stopwatch()..start();
  bool suspect = false;
  int read() {
    final t = _anchor + watch.elapsedMilliseconds;
    if ((DateTime.now().millisecondsSinceEpoch - t).abs() > 120000)
      suspect = true;
    return t;
  }

  void resume() {
    read();
    _anchor = DateTime.now().millisecondsSinceEpoch;
    watch.reset();
  }
}

class Span {
  final String id, subject, session;
  final int start, end;
  const Span(this.id, this.subject, this.session, this.start, this.end);
  int inside(int a, int b) => max(0, min(end, b) - max(start, a));
}

class Totals {
  final subjects = <String, int>{},
      sessions = <String, int>{},
      last = <String, int>{};
  final parts = <Span>[];
  final conflicts = <({int start, int end, List<Span> choices, Span winner})>[];
  final invalid = <String>{};
  int total = 0;
  void add(Span owner, int start, int end) {
    if (end <= start) return;
    total += end - start;
    subjects[owner.subject] = (subjects[owner.subject] ?? 0) + end - start;
    sessions[owner.session] = (sessions[owner.session] ?? 0) + end - start;
    last[owner.subject] = end;
    parts.add(Span(owner.id, owner.subject, owner.session, start, end));
  }

  int window(int a, int b, [String? subject]) => parts
      .where((p) => subject == null || p.subject == subject)
      .fold(0, (sum, p) => sum + p.inside(a, b));
}

int priority(Span a, Span b) =>
    a.start == b.start ? a.id.compareTo(b.id) : b.start.compareTo(a.start);
Totals sweep(
  Iterable<Span> spans, [
  Iterable<Span> overrides = const [],
  bool details = false,
]) {
  final changes = SplayTreeMap<int, List<void Function()>>();
  final active = SplayTreeSet<Span>(priority),
      rules = SplayTreeSet<Span>(priority);
  final groups = <String, SplayTreeSet<Span>>{};
  void at(int t, void Function() f) => (changes[t] ??= []).add(f);
  for (final p in spans) {
    if (p.end <= p.start) continue;
    final g = groups[p.subject] ??= SplayTreeSet<Span>(priority);
    at(p.start, () {
      active.add(p);
      g.add(p);
    });
    at(p.end, () {
      active.remove(p);
      g.remove(p);
    });
  }
  for (final p in overrides) {
    if (p.end > p.start) {
      at(p.start, () => rules.add(p));
      at(p.end, () => rules.remove(p));
    }
  }
  final result = Totals();
  int? prev;
  for (final e in changes.entries) {
    if (prev != null && active.isNotEmpty) {
      var winner = active.first;
      if (rules.isNotEmpty) {
        final rule = rules.first, g = groups[rule.subject];
        if (g != null && g.isNotEmpty) {
          winner = g.first;
        } else {
          result.invalid.add(rule.id);
        }
      }
      result.add(winner, prev, e.key);
      if (details && active.length > 1)
        result.conflicts.add((
          start: prev,
          end: e.key,
          choices: active.toList(),
          winner: winner,
        ));
    }
    for (final f in e.value) {
      f();
    }
    prev = e.key;
  }
  return result;
}

Iterable<Span> fragments(
  Iterable<Json> rows,
  int now, {
  bool finished = true,
}) sync* {
  for (final s in rows) {
    if (s['deleted'] == true || finished && s['state'] != 'done') continue;
    for (final p in s['parts']) {
      yield Span(p['id'], s['subject'], s['id'], p['start'], p['end'] ?? now);
    }
  }
}

Iterable<Span> corrections(Iterable<Json> rows) => rows
    .where((r) => r['deleted'] != true)
    .map((r) => Span(r['id'], r['subject'], '', r['start'], r['end']));
void validateParts(List parts, int now) {
  if (parts.isEmpty) throw StateError('请至少保留一个片段');
  int? last;
  for (final p in parts) {
    final int a = p['start'], b = p['end'];
    if (a >= b || b > now || last != null && a < last)
      throw StateError('请按先后顺序填写，片段不能重叠或晚于现在');
    last = b;
  }
}
