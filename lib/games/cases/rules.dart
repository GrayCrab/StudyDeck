import 'dart:math';
import '../../domain/time.dart';

const boxPrice = 120;
const rarity = ['常见', '稀有', '史诗', '典藏', '特别'];
const edges = [8081, 9615, 9915, 9975, 10000], offsets = [0, 4, 7, 9, 11, 12];
int grade(int roll) => edges.indexWhere((edge) => roll < edge);
int quality(int type) => offsets.indexWhere((edge) => edge > type) - 1;
int weight(int rank) => edges[rank] - (rank == 0 ? 0 : edges[rank - 1]);
final odds = [for (int i = 0; i < 5; i++) '${weight(i) / 100}%'];
final single = [
  for (int i = 0; i < 5; i++)
    '${(weight(i) / 100 / (offsets[i + 1] - offsets[i])).toStringAsFixed(4)}%',
];

const scale = 10000000;
const conditions = ['崭新出厂', '略有磨损', '久经沙场', '破碎不堪', '战痕累累'];
int wearValue(Json p) => p['wear7'] ?? p['wear'] * 1000;
String decimal(int value) => (value / scale).toStringAsFixed(7);
String wear(int n) =>
    conditions[const [
      700000,
      1500000,
      3800000,
      4500000,
      scale + 1,
    ].indexWhere((limit) => n < limit)];

// Box-Muller with rejection (no probability spikes at either bound).
int normalWear(
  int Function(int) pick,
  double mean,
  double sigma,
  int low,
  int high,
) {
  const span = 1 << 30;
  for (int i = 0; i < 128; i++) {
    final u = (pick(span) + .5) / span, v = (pick(span) + .5) / span;
    final sample = mean + sigma * sqrt(-2 * log(u)) * cos(2 * pi * v);
    if (sample >= low && sample <= high) return sample.round();
  }
  throw StateError('随机源异常，请重新提交');
}

Json rollItem(int box, int rank, int Function(int) pick, int value) => {
  'box': box,
  'type': offsets[rank] + pick(offsets[rank + 1] - offsets[rank]),
  'pattern': pick(1000),
  'wear7': value,
};
Json draw(int box, [int Function(int)? next]) {
  if (box < 0 || box >= 3) throw StateError('未知箱子');
  final pick = next ?? Random.secure().nextInt;
  final rank = grade(pick(10000));
  return rollItem(
    box,
    rank,
    pick,
    normalWear(pick, .21 * scale, .145 * scale, 0, scale),
  );
}

int requiredCount(int rank) => rank == 3 ? 5 : 10;
bool collectible(Json e) => e['kind'] == 'box' || e['kind'] == 'trade';
List<Json> inventory(Iterable<Json> events) {
  final spent = {
    for (final e in events)
      if (e['kind'] == 'trade') ...(e['payload']['inputs'] as List),
  };
  return events
      .where((e) => collectible(e) && !spent.contains(e['id']))
      .toList();
}

class Contract {
  final List<String> ids;
  final List<Json> parts;
  Contract(this.ids, Map<String, Json> entries)
    : parts = [
        for (final id in ids)
          entries[id]?['payload'] as Json? ??
              (throw const FormatException('汰换材料缺失或已消耗')),
      ] {
    if (ids.isEmpty ||
        ids.toSet().length != ids.length ||
        rank >= 4 ||
        ids.length != requiredCount(rank) ||
        parts.any((p) => quality(p['type']) != rank)) {
      throw const FormatException('汰换需要足量、同等级且不同编号的材料');
    }
  }
  int get rank => quality(parts.first['type']);
  int get low => max(0, parts.map(wearValue).reduce(min) - 500000);
  int get high => min(scale, parts.map(wearValue).reduce(max) + 500000);
  double get mean =>
      parts.map(wearValue).reduce((a, b) => a + b) / parts.length;
  Json generate() {
    final pick = Random.secure().nextInt;
    final box = parts[pick(parts.length)]['box'];
    return {
      ...rollItem(
        box,
        rank + 1,
        pick,
        normalWear(pick, mean, (high - low) / 6, low, high),
      ),
      'inputs': ids,
    };
  }

  void verify(Json output) {
    if (quality(output['type']) != rank + 1 ||
        !parts.any((p) => p['box'] == output['box']) ||
        wearValue(output) < low ||
        wearValue(output) > high) {
      throw const FormatException('汰换产物不符合材料等级、主题或磨损范围');
    }
  }
}

void validateContracts(List<Json> events) {
  final entries = {
    for (final e in events.where(collectible)) e['id'] as String: e,
  };
  final spent = <String>{};
  for (final e in events.where((e) => e['kind'] == 'trade')) {
    final Json p = e['payload'];
    final inputs = List<String>.from(p['inputs']);
    Contract(inputs, entries).verify(p);
    for (final id in inputs) {
      if (!spent.add(id)) throw const FormatException('同一藏品被多份合同消耗，已取消合并');
    }
  }
}
