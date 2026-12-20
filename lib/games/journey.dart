import '../domain/time.dart';
import '../data/library.dart';
import 'dart:math';

const visitors = ['薄荷小龟', '桃花章鱼', '云翼鳐', '蓝湾幼鲸', '琥珀海龟', '星点章鱼', '月光蝠鲼', '流金鲸'];
const gates = [0, 10, 30, 60, 180, 600, 1500, 3000];
final visitIds = List.generate(gates.length, (i) => i);
const routes = [0, 2, 4];
const courses = ['晨雾林道', '熔岩峡谷', '极光天桥'];
int challenge(int ms) => ms ~/ (25 * minute);
String refreshHint(int ms) => '再学习 ${25 - ms ~/ minute % 25} 分钟更新挑战布局';

bool available(int i, int total, Set<String> owned) =>
    total >= gates[i] * minute || owned.contains(unlocks[gates[i]]);
String distance(int i, int total) {
  final n = max(0, (gates[i] * minute - total + minute - 1) ~/ minute);
  return n == 0
      ? '已达成'
      : n < 60
      ? '还差 $n 分钟'
      : '还差 ${n ~/ 60} 小时${n % 60 == 0 ? "" : " ${n % 60} 分钟"}';
}

String prize(int i) => [
  visitors[i],
  if (routes.contains(i)) courses[routes.indexOf(i)],
].join(' + ');

extension Journey on Library {
  bool reached(int i) => available(i, saved.total, owned);
  int get visitor {
    final v = prefs['visitor'];
    if (v is int && v >= 0 && v < gates.length && reached(v)) return v;
    return visitIds.lastWhere(reached);
  }

  int? get nextVisit => visitIds.where((i) => !reached(i)).firstOrNull;
  int get targetVisit {
    final id = prefs['targetVisit'];
    return id is int && id > 0 && id < gates.length && !reached(id)
        ? id
        : nextVisit ?? 7;
  }

  int stars(int i) => prefs['photo$i'] ?? 0;
  int get photos => visitIds.where((i) => stars(i) > 0).length;
  Future<void> personalBest(String key, int score) => write(() async {
    if (score > (prefs[key] ?? 0)) await db.pref(key, score);
  });
}
