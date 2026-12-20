import '../games/cases/rules.dart';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import '../games/aquarium/shop.dart';
import 'time.dart';

String digest(Object value) =>
    sha256.convert(utf8.encode(jsonEncode(value))).toString();

class Wallet {
  final int ms;
  final Map<String, Json> charged = {};
  Wallet(this.ms, Iterable<Json> events) {
    for (final e in events) {
      if (e['kind'] == 'trade') continue;
      final String key = e['kind'] == 'decor'
          ? 'decor:${e['payload']['item']}'
          : e['id'];
      if (!charged.containsKey(key) ||
          e['id'].compareTo(charged[key]!['id']) < 0)
        charged[key] = e;
    }
  }
  int get earned => ms ~/ minute;
  int get spent =>
      charged.values.fold<int>(0, (s, e) => s + (e['cost'] as int));
  int get balance => max(earned - spent, 0);
  int get debt => max(spent - earned, 0);
  int need(int cost) => max(0, (spent + cost) * minute - ms);
  bool owns(String item) => charged.containsKey('decor:$item');
}

enum Kind { decor, expedition, box, trade }

class Purchase {
  final String id;
  final Kind kind;
  final Json params;
  Purchase(this.id, this.kind, this.params);
  int get cost => switch (kind) {
    Kind.decor => prices[params['item']] ?? (throw StateError('未知装饰')),
    Kind.expedition =>
      params['minutes'] is int &&
              params['minutes'] >= 1 &&
              params['minutes'] <= 240
          ? params['minutes']
          : throw StateError('远征需 1–240 分钟'),
    Kind.box => params.containsKey('track') ? 0 : boxPrice,
    Kind.trade => 0,
  };
  String get title => switch (kind) {
    Kind.decor => params['item'],
    Kind.expedition => '余烬远征 · $cost 分钟',
    Kind.trade => '汰换合同',
    Kind.box => '星轨补给站 · 1 箱',
  };
  Json event(String device, int now, Json payload) => {
    'id': id,
    'device': device,
    'kind': kind.name,
    'cost': cost,
    'created': now,
    'version': kind == Kind.box || kind == Kind.trade ? 2 : 1,
    'payload': payload,
    'hash': digest(payload),
  };
}
