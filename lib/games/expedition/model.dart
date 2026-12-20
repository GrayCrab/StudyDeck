import 'dart:math';
import '../../domain/time.dart';
import '../../domain/wallet.dart';

const classes = ['小剑士', '星火法师', '风弓手'], lands = ['苔石林地', '赤铜矿坑', '星夜浮岛'];
const foes = [
  ['史莱姆', '树灵', '古木王'],
  ['机械虫', '石像', '熔炉巨像'],
  ['云灵', '飞蜥', '星鲸'],
];
const gear = ['武器', '披风', '脚印'], dyes = ['原色', '铜', '银', '金'];
const heroAt = [0, 30, 90], landAt = [0, 30, 100];
const xpPerWave = [10, 20, 50], ironPerWave = [1, 3, 8];

class ExpeditionPlan {
  final int minutes;
  const ExpeditionPlan(this.minutes);
  int get bosses => minutes ~/ 10;
  int get elites => minutes ~/ 5 - bosses;
  int get ordinary => minutes - elites - bosses;
  int sum(List<int> values) =>
      ordinary * values[0] + elites * values[1] + bosses * values[2];
  int get xp => sum(xpPerWave);
  int get iron => sum(ironPerWave);
}

int endOf(Json e) =>
    (e['payload']['start'] as int) + (e['cost'] as int) * minute;
int complete(Json e, int now) =>
    ((now - (e['payload']['start'] as int)) ~/ minute)
        .clamp(0, e['cost'])
        .toInt();
int tier(int i) => i % 10 == 0
    ? 2
    : i % 5 == 0
    ? 1
    : 0;
String gearName(int i) =>
    '${lands[i ~/ 9]} · ${classes[i ~/ 3 % 3]} · ${gear[i % 3]}';
Json orderPayload(
  Json params,
  int now,
  Iterable<Json> events,
  String device,
  int count,
) {
  final int hero = params['hero'], map = params['map'];
  if (count < heroAt[hero] || count < landAt[map]) throw StateError('尚未解锁');
  final start = events
      .where((e) => e['device'] == device && e['kind'] == 'expedition')
      .fold<int>(now, (a, e) => max(a, endOf(e)));
  return {
    'hero': hero,
    'map': map,
    'start': start,
    'seed': Random.secure().nextInt(1 << 31),
  };
}

Json reward(Json e, int index) {
  final p = e['payload'], rank = tier(index);
  int roll(String use, int n) {
    for (int k = 0; ; k++) {
      final value = int.parse(
        digest([1, p['seed'], index, use, k]).substring(0, 8),
        radix: 16,
      );
      if (value < (1 << 32) ~/ n * n) return value % n;
    }
  }

  return {
    'id': '${e['id']}:$index',
    'order': e['id'],
    'index': index,
    'xp': xpPerWave[rank],
    'iron': ironPerWave[rank],
    if (roll('drop', 100) < [5, 25, 100][rank])
      'gear': p['map'] * 9 + p['hero'] * 3 + roll('gear', 3),
  };
}

class Report {
  final Iterable<Json> waves;
  Report(this.waves);
  late final xp = waves.fold<int>(0, (n, w) => n + (w['xp'] as int));
  late final iron = waves.fold<int>(0, (n, w) => n + (w['iron'] as int));
  late final drops = [
    for (final w in waves)
      if (w['gear'] != null) w['gear'] as int,
  ];
  int get level => 1 + xp ~/ 100;
  int get bosses => waves.where((w) => tier(w['index']) == 2).length;
}
