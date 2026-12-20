import '../games/cases/rules.dart';
import '../domain/session.dart';
import 'package:characters/characters.dart';
import '../domain/time.dart';
import '../domain/wallet.dart';
import 'library.dart';
import 'backup.dart';

typedef Resolve =
    Future<bool> Function(String title, String left, String right);

class Plan {
  final Records rows;
  final Map<String, String> aliases;
  final Package package;
  final String base;
  int added = 0, changed = 0, repeated = 0, conflicts = 0, removed = 0;
  Plan(this.rows, this.aliases, this.package, this.base);
  Totals get total =>
      sweep(fragments(rows['sessions']!, 0), corrections(rows['overrides']!));
  Wallet get wallet => Wallet(total.total, rows['game_events']!);
  String preview(Library l) {
    final after = total, old = l.saved, w = wallet;
    final raw = fragments(
      rows['sessions']!,
      0,
    ).fold<int>(0, (n, s) => n + s.end - s.start);
    final events = rows['game_events']!,
        incoming = package.data['game_events']!;
    final fresh = w.charged.length - Wallet(old.total, l.events).charged.length;
    final trades =
        events.where((e) => e["kind"] == "trade").length -
        l.events.where((e) => e["kind"] == "trade").length;
    final gain = after.total - old.total;
    return '来源 ${package.manifest['deviceId']}\n${DateTime.fromMillisecondsSinceEpoch(package.manifest['exportedAtUtc'])}\n新增 $added · 更新 $changed · 重复 $repeated · 删除 $removed · 冲突 $conflicts\n总时长 ${clock(old.total)} → ${clock(after.total)}\n净变化 ${gain < 0 ? "−" : "+"}${clock(gain.abs())} · 合并后重叠 ${clock(raw - after.total)}\n新增消费 $fresh · 重复 ${incoming.where((e) => e["kind"] != "trade").length - fresh}\n可用 ${w.balance} · 待抵扣 ${w.debt}\n新增合同 $trades · 库存 ${inventory(l.events).length} → ${inventory(events).length} · 在途订单 ${events.where((e) => e["kind"] == "expedition" && e["payload"]["start"] + e["cost"] * minute > l.now()).length}\n新增鱼塘收藏 ${rows["collections"]!.length - l.owned.length}';
  }
}

Future<Plan> planImport(Library l, Package package, Resolve decide) async {
  check(l.active == null, '请先结束学习');
  final incoming = package.data;
  validate(incoming, l.now());
  final local = await snapshot(l);
  final aliases = Map<String, String>.from(l.prefs['aliases'] ?? {});
  final plan = Plan(local, aliases, package, digest(local));
  final graph = <String, List>{
    for (final r in [...local['revisions']!, ...incoming['revisions']!])
      r['id']: r['parents'],
  };
  bool ancestor(String a, String b) {
    final queue = [b], seen = <String>{};
    while (queue.isNotEmpty) {
      final v = queue.removeLast();
      if (v == a) return true;
      if (seen.add(v)) queue.addAll(List<String>.from(graph[v] ?? []));
    }
    return false;
  }

  for (final k in [
    'revisions',
    'subjects',
    'sessions',
    'overrides',
    'collections',
    'milestone_receipts',
    'game_events',
    'wave_results',
  ]) {
    final index = {for (final r in local[k]!) r['id']: r};
    for (final source in incoming[k]!) {
      var r = Json.from(source);
      if (k == 'subjects' && aliases.containsKey(r['id'])) {
        plan.repeated++;
        continue;
      }
      if (r['subject'] != null)
        r['subject'] = aliases[r['subject']] ?? r['subject'];
      if (k == 'milestone_receipts') {
        final id = r['id'].split(':').first;
        if (aliases.containsKey(id))
          r['id'] = r['id'].replaceFirst(id, aliases[id]);
      }
      final old = index[r['id']];
      if (old != null) {
        if (!['subjects', 'sessions', 'overrides'].contains(k)) {
          check(digest(old) == digest(r), '同一 ID 的内容不一致 · $k');
          plan.repeated++;
          continue;
        }
        if (ancestor(r['rev'], old['rev'])) {
          plan.repeated++;
          continue;
        }
        if (!ancestor(old['rev'], r['rev'])) {
          plan.conflicts++;
          final useIncoming = await decide(
            '并发修改 · $k\n本机 ${old['name'] ?? old['note'] ?? old['subject']}\n传入 ${r['name'] ?? r['note'] ?? r['subject']}',
            '保留本机${old['deleted'] ? '删除' : ''}',
            '使用传入${r['deleted'] ? '删除' : ''}',
          );
          r = revision(useIncoming ? r : old, [old['rev'], r['rev']]);
        }
        if (k == 'subjects')
          for (final key in ['cover', 'background']) {
            if (old[key] != null && !package.images.containsKey(r[key]))
              r[key] = old[key];
          }
        plan.changed++;
      } else {
        if (k == 'subjects' && r['archived'] != true) {
          final same = index.values
              .where(
                (s) =>
                    s['archived'] != true &&
                    s['name'].toLowerCase() == r['name'].toLowerCase(),
              )
              .firstOrNull;
          if (same != null) {
            plan.conflicts++;
            if (await decide('同名科目 · ${r['name']}', '改名保留', '合并到已有科目')) {
              aliases[r['id']] = same['id'];
              continue;
            }
            r = revision({
              ...r,
              'name':
                  '${(r['name'] as String).characters.take(33)} · ${r['id'].substring(0, 4)}',
            });
          }
        }
        if (k != 'revisions') plan.added++;
      }
      if (k == 'overrides' && r['deleted'] != true) {
        for (final o in index.values.toList()) {
          if (o['id'] == r['id'] ||
              o['deleted'] == true ||
              o['subject'] == r['subject'] ||
              r['start'] >= o['end'] ||
              o['start'] >= r['end'])
            continue;
          plan.conflicts++;
          final use = await decide(
            '时间归属冲突 · 覆盖区间将按选择拆分',
            lName(local, o),
            lName(local, r),
          );
          final loser = use ? o : r, winner = use ? r : o;
          if (loser['start'] < winner['start']) {
            final left = revision({
              ...loser,
              'id': uid(),
              'end': winner['start'],
            });
            index[left['id']] = left;
          }
          if (loser['end'] > winner['end']) {
            final right = revision({
              ...loser,
              'id': uid(),
              'start': winner['end'],
            });
            index[right['id']] = right;
          }
          final deleted = revision({...loser, 'deleted': true});
          if (use) {
            index[o['id']] = deleted;
          } else {
            r = deleted;
            break;
          }
        }
      }
      if (r['deleted'] == true) plan.removed++;
      index[r['id']] = r;
    }
    local[k] = index.values.toList();
  }
  final revisions = {for (final r in local['revisions']!) r['id']: r};
  for (final k in ['subjects', 'sessions', 'overrides']) {
    for (final r in local[k]!) {
      revisions[r['rev']] = {'id': r['rev'], 'parents': r['parents']};
    }
  }
  local['revisions'] = revisions.values.toList();
  validate(local, l.now());
  return plan;
}

String lName(Records data, Json o) =>
    data['subjects']!.firstWhere((s) => s['id'] == o['subject'])['name'];
Future<void> commitPlan(Library l, Plan plan, {bool restore = false}) =>
    l.write(() async {
      check(
        l.active == null && digest(await snapshot(l)) == plan.base,
        '预览后数据变化，请重新预览',
      );
      if (restore) {
        await l.db.customStatement('DELETE FROM segments');
        for (final table in tables) {
          await l.db.customStatement('DELETE FROM $table');
        }
      }
      for (final k in tables) {
        for (final r in plan.rows[k]!) {
          await l.db.put(k, r);
        }
      }
      await l.db.pref('aliases', plan.aliases);
      await l.db.put('import_history', {
        'id': plan.package.hash,
        'at': l.now(),
        'added': plan.added,
        'changed': plan.changed,
      });
    }, awards: true);
