import 'dart:async';
import 'package:characters/characters.dart';

import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/session.dart';
import '../domain/activity.dart';
import '../domain/oj.dart';
import '../domain/drop.dart';
import '../domain/time.dart';
import 'database.dart';

class Library extends ChangeNotifier {
  final LibraryDb db;
  final int Function() now;
  Library(this.db, this.now);
  late String device;
  List<Json> subjects = [], sessions = [], rules = [], events = [], waves = [];
  Map<String, dynamic> prefs = {};
  Set<String> owned = {}, receipts = {};
  Json? active;
  Totals saved = Totals(), preview = Totals();
  int anchor = 0;
  int today = 0, fortnight = 0;
  Map<String, int> recent = {};
  bool suspect = false;
  List<String> news = [];
  tz.Location get zone => tz.getLocation(prefs['zone'] ?? 'Asia/Shanghai');
  Json subject(String id) => subjects.firstWhere((s) => s['id'] == id);
  String name(String id) => subject(id)['name'];
  Future<void> init() async {
    device = await db.device();
    await refresh();
    if (studyLevel(saved.total) <= highest('study') &&
        acLevel(prefs['acmSolved'] ?? 0) <= highest('acm'))
      return;
    await db.transaction(() async {
      await recordLevel('study', studyLevel(saved.total));
      await recordLevel('acm', acLevel(prefs['acmSolved'] ?? 0));
    });
    await refresh();
  }

  List<LevelDrop> drops = [];
  int highest(String track) => prefs['drop.$track'] ?? 1;
  Future<void> recordLevel(String track, int level) async {
    if (level > highest(track)) await db.pref('drop.$track', level);
  }

  Future<void> refresh() async {
    subjects = await db.rows('subjects');
    sessions = await db.rows('sessions');
    rules = await db.rows('overrides');
    events = await db.rows('game_events');
    waves = await db.rows('wave_results');
    prefs = {for (final r in await db.rows('preferences')) r['id']: r['value']};
    final opened = {for (final e in events) e['id']};
    drops = [
      for (final track in [
        'study',
        'acm',
        for (final key in prefs.keys)
          if (key.startsWith('drop.pass-')) key.substring(5),
      ])
        for (int level = 2; level <= highest(track); level++)
          LevelDrop(track, level),
    ]..removeWhere((d) => opened.contains(d.id));
    owned = {for (final r in await db.rows('collections')) r['id']};
    receipts = {for (final r in await db.rows('milestone_receipts')) r['id']};
    active = sessions.where((s) => s['state'] != 'done').firstOrNull;
    anchor = now();
    saved = sweep(fragments(sessions, anchor), corrections(rules), true);
    preview = active == null
        ? saved
        : sweep(
            fragments(sessions, anchor, finished: false),
            corrections(rules),
          );
    cacheWindows(anchor);
    notifyListeners();
  }

  void cacheWindows(int at) {
    today = midnight(zone, at);
    fortnight = midnight(zone, at, -13);
    recent = {};
    for (final p in preview.parts) {
      recent[p.subject] = (recent[p.subject] ?? 0) + p.inside(fortnight, at);
    }
    dayBase = preview.window(today, at);
    recentBase = recent.values.fold<int>(0, (a, b) => a + b);
  }

  int dayBase = 0, recentBase = 0;
  int since(int start, int t, [String? id]) {
    final a = anchor > start ? anchor : start;
    return running && (id == null || active!['subject'] == id) && t > a
        ? t - a
        : 0;
  }

  bool get running => active?['state'] == 'running';
  int extra(int t, [String? id]) =>
      running && (id == null || active!['subject'] == id) && t > anchor
      ? t - anchor
      : 0;
  int elapsed(int t) => active == null
      ? 0
      : fragments([active!], t, finished: false).fold<int>(
          0,
          (sum, p) => sum + (p.end - p.start).clamp(0, 1 << 60).toInt(),
        );
  Future<void> _tail = Future.value();
  Future<void> write(Future<void> Function() action, {bool awards = false}) {
    final result = _tail.then((_) async {
      news = [];
      await db.transaction(() async {
        await action();
        if (awards) await unlock();
      });
      await refresh();
    });
    _tail = result.catchError((Object _) {});
    return result;
  }

  Future<void> unlock() async {
    final totals = sweep(
      fragments(await db.rows('sessions'), now()),
      corrections(await db.rows('overrides')),
    );
    await recordLevel('study', studyLevel(totals.total));
    for (final entry in unlocks.entries) {
      if (entry.key * minute <= totals.total && !owned.contains(entry.value)) {
        await db.put('collections', {'id': entry.value});
        if (entry.key > 0) news.add(entry.value);
      }
    }
    for (final e in totals.subjects.entries) {
      for (final h in milestones) {
        final id = '${e.key}:$h';
        if (e.value >= h * hour && !receipts.contains(id)) {
          await db.put('milestone_receipts', {'id': id});
          news.add('达成 $h 小时');
        }
      }
    }
  }

  Future<void> preference(String key, dynamic value) => write(() async {
    if (key == 'acmSolved') await recordLevel('acm', acLevel(value));
    await db.pref(key, value);
  });
  Future<void> saveSubject(Json input) => write(() async {
    final String name = input['name'].trim();
    if (name.isEmpty ||
        name.characters.length > 40 ||
        (input['intro'] ?? '').toString().characters.length > 300)
      throw StateError('名称需 1–40 字，简介最多 300 字');
    if (input['archived'] != true &&
        subjects.any(
          (s) =>
              s['id'] != input['id'] &&
              s['archived'] != true &&
              s['name'].toLowerCase() == name.toLowerCase(),
        ))
      throw StateError('已有同名科目，请改名');
    if (input['archived'] == true &&
        active != null &&
        input['id'] == active!['subject'])
      throw StateError('请先结束学习');
    await db.put(
      'subjects',
      revision({
        'id': uid(),
        'created': now(),
        'favorite': false,
        'archived': false,
        'intro': '',
        ...input,
        'name': name,
      }),
    );
  });
  Future<void> timer(
    String action, {
    String? id,
    String? expected,
    int? until,
  }) => write(
    () async {
      final s = active, t = now();
      if (expected != null && s?['id'] != expected) return;
      if (action == 'running') {
        if (subject(id!)['archived'] == true) throw StateError('请先恢复科目');
        if (s == null || s['subject'] != id) {
          if (s != null) {
            if (expected == null) throw StateError('请先确认切换科目');
            await db.put(
              'sessions',
              transition(s, 'done', t, suspect: suspect),
            );
          }
          await db.put('sessions', begin(id, device, t));
          return;
        }
      }
      if (s == null || s['state'] == action) return;
      if (until != null && (until > t || until < s['parts'].last['start']))
        throw StateError('结束时间不在当前片段内');
      await db.put(
        'sessions',
        transition(s, action, until ?? t, suspect: suspect),
      );
    },
    awards:
        action == 'done' ||
        id != null && active != null && active!['subject'] != id,
  );
  Future<void> edit(Json row) => write(() async {
    if (active != null) throw StateError('请先结束当前学习');
    final List parts = row['parts'];
    if (row['deleted'] != true) validateParts(parts, now());
    subject(row['subject']);
    await db.put(
      'sessions',
      revision({
        'device': device,
        'source': 'manual',
        'note': '',
        'id': uid(),
        ...row,
        'state': 'done',
        'start': parts.first['start'],
        'end': parts.last['end'],
      }),
    );
  }, awards: true);
  Future<void> assign(Json row) => write(() async {
    if (active != null) throw StateError('请先结束当前学习');
    await db.put('overrides', revision({'id': uid(), ...row}));
  }, awards: true);
}
