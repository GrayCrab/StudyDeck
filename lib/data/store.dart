import '../domain/time.dart';
import '../domain/drop.dart';
import '../domain/wallet.dart';
import 'library.dart';
import '../games/cases/catalog.dart';
import '../games/expedition/model.dart';

extension Store on Library {
  Wallet get wallet => Wallet(saved.total, events);
  List<String> get decorations => [
    ...owned,
    ...List<String>.from(prefs['decor'] ?? []),
  ];
  Future<Json> buy(Purchase order) async {
    late Json result;
    await write(() async {
      final prior = await db.rows('game_events');
      final exists = prior.where((e) => e['id'] == order.id).firstOrNull;
      if (exists != null) {
        result = exists;
        return;
      }
      final totals = sweep(
        fragments(await db.rows('sessions'), now()),
        corrections(await db.rows('overrides')),
      );
      final w = Wallet(totals.total, prior);
      if (order.kind == Kind.box && order.params.containsKey('track')) {
        final drop = LevelDrop(order.params['track'], order.params['level']);
        if (!drop.matches(order, device) || drop.level > highest(drop.track)) {
          throw StateError('升级奖励不可用');
        }
      }
      if (order.kind == Kind.decor && w.owns(order.params['item']))
        throw StateError('已拥有这件装饰');
      if (order.cost > 0 && w.need(order.cost) > 0)
        throw StateError('还需学习 ${clock(w.need(order.cost) + 999)}');
      final at = now();
      if (order.kind == Kind.trade) {
        final locked = List<String>.from(prefs['locked'] ?? []).toSet();
        if (List<String>.from(order.params['inputs']).any(locked.contains)) {
          throw StateError('请先解除藏品锁定');
        }
      }
      final Json payload = switch (order.kind) {
        Kind.decor => {'item': order.params['item']},
        Kind.expedition => orderPayload(
          order.params,
          at,
          prior,
          device,
          waves.length,
        ),
        Kind.trade => Contract(List<String>.from(order.params["inputs"]), {
          for (final e in inventory(prior)) e["id"] as String: e,
        }).generate(),
        Kind.box => {
          ...draw(order.params['box']),
          if (order.params.containsKey('track')) ...{
            'track': order.params['track'],
            'level': order.params['level'],
          },
        },
      };
      result = order.event(device, at, payload);
      await db.put('game_events', result);
      if (collectible(result)) await db.pref('unseen', order.id);
      if (order.kind == Kind.trade) {
        for (final key in ['display', 'fav']) {
          await db.pref(
            key,
            List<String>.from(prefs[key] ?? [])
              ..removeWhere((id) => payload['inputs'].contains(id)),
          );
        }
      }
    });
    return result;
  }
}
