import '../domain/time.dart';
import '../games/expedition/model.dart';
import 'library.dart';

extension Expeditions on Library {
  Iterable<Json> get orders => events.where((e) => e['kind'] == 'expedition');
  Iterable<Json> get pending => orders.where((e) => endOf(e) > now());
  Json? get current {
    final active = pending.where((e) => e['payload']['start'] <= now());
    return active.where((e) => e['id'] == prefs['watch']).firstOrNull ??
        active.where((e) => e['device'] == device).firstOrNull ??
        active.firstOrNull;
  }

  Future<void> settle() async {
    if (orders.isEmpty) return;
    final at = now(), done = waves.map((w) => w['id']).toSet();
    final missing = [
      for (final e in orders)
        for (int i = 1; i <= complete(e, at); i++)
          if (!done.contains('${e['id']}:$i')) reward(e, i),
    ];
    if (missing.isEmpty) return;
    await write(() async {
      for (final w in missing) {
        await db.put('wave_results', w);
      }
    });
  }

  Json stage() {
    final e = current, p = e?['payload'];
    final elapsed = e == null ? 0 : now() - (p['start'] as int);
    return {
      'hero': p?['hero'] ?? 0,
      'map': p?['map'] ?? 0,
      'elapsed': elapsed,
      'wave': e == null ? 0 : elapsed ~/ minute + 1,
      'remaining': e == null ? 0 : e['cost'] - elapsed ~/ minute,
      'dye': prefs['dye'] ?? 0,
      'gear': [for (int i = 0; i < 3; i++) prefs['gear$i'] ?? -1],
      'flag': (Report(waves).level ~/ 5).clamp(0, 4),
      'eco': prefs['eco'] == true,
    };
  }
}
