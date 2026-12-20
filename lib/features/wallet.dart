import 'package:material_ui/material_ui.dart';
import '../data/library.dart';
import '../data/store.dart';
import '../domain/time.dart';
import '../domain/wallet.dart';
import '../domain/session.dart';
import '../games/aquarium/pond.dart';
import '../games/aquarium/shop.dart';
import 'common.dart';

Future<Json?> checkout(
  BuildContext context,
  Library l,
  Kind kind,
  Json params,
) async {
  final order = Purchase(uid(), kind, params), w = l.wallet;
  final need = w.need(order.cost);
  if (need > 0) {
    message(context, '还需有效学习 ${clock(need + 999)}');
    return null;
  }
  if (!await confirm(
    context,
    '确认使用时分',
    '${order.title}\n消费 ${order.cost} 时分 · 余额 ${w.balance} → ${w.balance - order.cost}\n确认后不可退回',
  ))
    return null;
  try {
    return await l.buy(order);
  } catch (e) {
    if (context.mounted) message(context, e);
    return null;
  }
}

Widget walletButton(BuildContext c, Library l) {
  final w = l.wallet;
  return TextButton.icon(
    icon: const Icon(Icons.toll, color: gold),
    label: Text(
      '可用 ${w.balance} 时分${w.debt == 0 ? '' : ' · 待抵扣 ${w.debt}'}',
      style: const TextStyle(color: gold),
    ),
    onPressed: () => showDialog(
      context: c,
      builder: (d) => AlertDialog(
        insetPadding: const EdgeInsets.all(12),
        title: const Text('时分钱包'),
        content: SizedBox(
          width: 460,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                '累计获得 ${w.earned}   消费 ${w.spent}\n可用 ${w.balance}   待抵扣 ${w.debt}\n每 60 秒已结算学习获得 1 时分。余秒跨天保留。',
              ),
              section('消费明细'),
              for (final e
                  in w.charged.values.toList()
                    ..sort((a, b) => b['created'].compareTo(a['created'])))
                ListTile(
                  title: Text(
                    e['payload']['item'] ??
                        (e['kind'] == 'box' ? '星轨补给站' : '余烬远征'),
                  ),
                  subtitle: Text(stamp(l, e['created'])),
                  trailing: Text('− ${e['cost']}'),
                ),
              section('有效学习贡献'),
              for (final s in l.sessions.reversed.where(
                (s) => l.saved.sessions.containsKey(s['id']),
              ))
                ListTile(
                  title: Text(l.name(s['subject'])),
                  subtitle: Text(stamp(l, s['start'])),
                  trailing: Text(clock(l.saved.sessions[s['id']]!)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('返回'),
          ),
        ],
      ),
    ),
  );
}

class Shop extends StatelessWidget {
  final Library l;
  final List<int> fish;
  const Shop(this.l, this.fish, {super.key});
  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: const Text('布置与商店'),
    subtitle: const Text('装饰永久拥有 · 可免费试摆'),
    children: [
      for (final e in prices.entries)
        ListTile(
          title: Text(e.key),
          subtitle: Text(l.wallet.owns(e.key) ? '已拥有' : '${e.value} 时分'),
          trailing: l.wallet.owns(e.key)
              ? Switch(
                  value: l.decorations.contains(e.key),
                  onChanged: (on) {
                    final list = List<String>.from(l.prefs['decor'] ?? []);
                    if (on) {
                      list.add(e.key);
                    } else {
                      list.remove(e.key);
                    }
                    l.preference('decor', list);
                  },
                )
              : TextButton(
                  onPressed: () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: Text(e.key),
                        content: SizedBox(
                          width: 440,
                          height: 190,
                          child: Pond(
                            l.saved.total,
                            fish: fish,
                            decorations: [...l.decorations, e.key],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(d),
                            child: const Text('返回'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(d, true),
                            child: Text('购买 · ${e.value} 时分'),
                          ),
                        ],
                      ),
                    );
                    if (yes == true && context.mounted) {
                      final result = await checkout(context, l, Kind.decor, {
                        'item': e.key,
                      });
                      if (result != null)
                        await l.preference('decor', [
                          ...?l.prefs['decor'] as List?,
                          e.key,
                        ]);
                    }
                  },
                  child: const Text('试摆'),
                ),
        ),
    ],
  );
}
