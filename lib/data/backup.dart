import '../games/cases/rules.dart';
import 'dart:convert';
import 'package:characters/characters.dart';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import '../domain/time.dart';
import '../domain/drop.dart';
import '../domain/session.dart';
import '../domain/wallet.dart';
import '../games/expedition/model.dart';
import 'library.dart';

const tables = [
  'subjects',
  'sessions',
  'overrides',
  'revisions',
  'collections',
  'milestone_receipts',
  'game_events',
  'wave_results',
];
const maxArchive = 500 * 1024 * 1024;
typedef Records = Map<String, List<Json>>;
final hashKey = RegExp(r'^[a-f0-9]{64}$');
final uuidKey = RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$');
void check(bool ok, String why) {
  if (!ok) throw FormatException(why);
}

String sha(List<int> bytes) => sha256.convert(bytes).toString();

Future<Records> snapshot(Library l) => l.db.transaction(() async {
  final data = <String, List<Json>>{};
  for (final name in tables) {
    data[name] = await l.db.rows(name);
  }
  data['sessions']!.removeWhere((r) => r['state'] != 'done');
  return data;
});
Uint8List pack(
  Records data,
  String device,
  int now,
  Map<String, Uint8List> images, {
  int version = 2,
}) {
  final files = {
    'data.json': utf8.encode(jsonEncode(data)),
    for (final e in images.entries) 'covers/${e.key}': e.value,
  };
  final manifest = {
    'schemaVersion': version,
    'exportId': uid(),
    'deviceId': device,
    'exportedAtUtc': now,
    'counts': {for (final e in data.entries) e.key: e.value.length},
    'sha256': {for (final e in files.entries) e.key: sha(e.value)},
  };
  files['manifest.json'] = utf8.encode(jsonEncode(manifest));
  check(
    files.length <= 10000 &&
        files.values.fold<int>(0, (n, b) => n + b.length) <= maxArchive,
    '档案过大',
  );
  final zip = Archive();
  for (final e in files.entries) {
    zip.addFile(ArchiveFile(e.key, e.value.length, e.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(zip));
}

class Package {
  final Records data;
  final Json manifest;
  final Map<String, Uint8List> images;
  final String hash;
  Package(this.data, this.manifest, this.images, this.hash);
}

Package unpack(Uint8List bytes) {
  check(bytes.length <= maxArchive, '文件超过 500 MB');
  final decoder = ZipDecoder(), files = <String, Uint8List>{};
  final archive = decoder.decodeBytes(bytes, throwOnError: true);
  check(
    archive.length <= 10000 &&
        decoder.directory.fileHeaders.length == archive.length,
    '文件数异常或重复',
  );
  int size = 0;
  for (final f in archive) {
    final name = f.name;
    check(
      f.isFile &&
          !f.isSymbolicLink &&
          !files.containsKey(name) &&
          (name == 'manifest.json' ||
              name == 'data.json' ||
              name.startsWith('covers/') &&
                  hashKey.hasMatch(name.substring(7))),
      '非法路径或重复条目',
    );
    size += f.size;
    check(size <= maxArchive && f.size >= 0, '解压体积过大');
    final data = f.content;
    check(data.length == f.size, '解压长度异常');
    files[name] = data;
  }
  final Json m = jsonDecode(utf8.decode(files.remove('manifest.json')!));
  check([1, 2].contains(m['schemaVersion']), '不支持此版本，请升级');
  check(
    uuidKey.hasMatch(m['deviceId']) &&
        uuidKey.hasMatch(m['exportId']) &&
        m['exportedAtUtc'] is int,
    '档案标识错误',
  );
  check(m['sha256'].length == files.length, '摘要缺失');
  for (final f in files.entries) {
    final h = sha(f.value);
    check(
      m['sha256'][f.key] == h &&
          (f.key == 'data.json' ||
              f.key == 'covers/$h' && f.value.length <= 10 * 1024 * 1024),
      '摘要不匹配或封面过大',
    );
  }
  final Json raw = jsonDecode(utf8.decode(files.remove('data.json')!));
  final data = <String, List<Json>>{};
  for (final k in tables) {
    if (m['schemaVersion'] == 1 &&
        ['game_events', 'wave_results'].contains(k) &&
        raw[k] == null) {
      data[k] = [];
      continue;
    }
    final rows = List<Json>.from(raw[k]);
    check(
      rows.length == m['counts'][k] &&
          rows.map((r) => r['id'] as String).toSet().length == rows.length,
      '条目数异常 $k',
    );
    data[k] = rows;
  }
  return Package(data, m, {
    for (final f in files.entries) f.key.substring(7): f.value,
  }, sha(bytes));
}

void validate(Records data, int now) {
  final subjects = data['subjects']!.map((s) => s['id']).toSet();
  final revisions = data['revisions']!.map((s) => s['id']).toSet();
  final segments = <String>{};
  final names = <String>{};
  for (final r in data['collections']!) {
    check(unlocks.containsValue(r['id']), '未知鱼塘收藏');
  }
  for (final r in data['revisions']!) {
    check(
      uuidKey.hasMatch(r['id']) &&
          (r['parents'] as List).every(revisions.contains),
      '缺少修订祖先',
    );
  }
  for (final k in ['subjects', 'sessions', 'overrides']) {
    for (final r in data[k]!) {
      check(
        uuidKey.hasMatch(r['id']) &&
            revisions.contains(r['rev']) &&
            r['deleted'] is bool,
        '修订异常',
      );
      if (k == 'subjects') {
        check(
          (r['name'] as String).trim().isNotEmpty &&
              (r['name'] as String).characters.length <= 40 &&
              (r['archived'] == true ||
                  names.add(r['name'].trim().toLowerCase())) &&
              r['intro'] is String &&
              (r['intro'] as String).characters.length <= 300 &&
              r['created'] is int,
          '科目无效',
        );
        for (final field in ['cover', 'background']) {
          check(r[field] == null || hashKey.hasMatch(r[field]), '图片标识错误');
        }
        check(
          r['crop'] == null || r['crop'] is num && r['crop'].abs() <= 1,
          '裁剪无效',
        );
        continue;
      }
      check(subjects.contains(r['subject']), '缺少科目');
      if (k == 'sessions') {
        check(
          r['state'] == 'done' &&
              uuidKey.hasMatch(r['device']) &&
              r['start'] is int &&
              r['end'] is int &&
              r['note'] is String,
          '会话非法',
        );
        final List parts = r['parts'];
        if (parts.isNotEmpty) validateParts(parts, now);
        for (final p in parts) {
          check(
            uuidKey.hasMatch(p['id']) &&
                segments.add(p['id']) &&
                p['start'] >= -2208988800000,
            '片段非法',
          );
        }
      } else {
        check(
          r['start'] is int &&
              r['end'] is int &&
              r['start'] < r['end'] &&
              r['end'] <= now,
          '归属区间无效',
        );
      }
    }
  }
  final orders = <String, Json>{};
  for (final e in data['game_events']!) {
    final Json p = e['payload'];
    check(
      uuidKey.hasMatch(e['id']) &&
          uuidKey.hasMatch(e['device']) &&
          (e['version'] == 1 && e['kind'] != 'trade' ||
              e['version'] == 2 && collectible(e)) &&
          digest(p) == e['hash'] &&
          e['created'] is int &&
          e['cost'] is int,
      '消费事件无效',
    );
    final kind = Kind.values.byName(e['kind']);
    if (kind == Kind.box && p.containsKey('track')) {
      check(
        e['version'] == 2 &&
            p['track'] is String &&
            p['level'] is int &&
            LevelDrop(
              p['track'],
              p['level'],
            ).matches(Purchase(e['id'], kind, p), e['device']),
        '升级箱无效',
      );
    }
    check(
      (kind == Kind.box && e['version'] == 1
              ? 30
              : Purchase(e['id'], kind, {...p, 'minutes': e['cost']}).cost) ==
          e['cost'],
      '价格非法',
    );
    bool range(String key, int limit) =>
        p[key] is int && p[key] >= 0 && p[key] < limit;
    if (collectible(e))
      check(
        range('type', 12) &&
            range('box', 3) &&
            range('pattern', 1000) &&
            (e['version'] == 1
                ? !p.containsKey('wear7') && range('wear', 10000)
                : range('wear7', scale + 1)),
        '藏品无效',
      );
    if (kind == Kind.expedition) {
      check(
        range('map', 3) &&
            range('hero', 3) &&
            range('seed', 1 << 31) &&
            p['start'] is int &&
            p['start'] >= e['created'],
        '远征参数无效',
      );
      orders[e['id']] = e;
    }
  }
  validateContracts(data['game_events']!);
  for (final w in data['wave_results']!) {
    final e = orders[w['order']];
    check(
      e != null &&
          w['index'] is int &&
          w['index'] > 0 &&
          w['index'] <= e['cost'] &&
          digest(reward(e, w['index'])) == digest(w),
      '波次越界或结果不符',
    );
  }
}
