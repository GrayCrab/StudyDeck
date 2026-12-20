import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../../data/expeditions.dart';
import '../../domain/wallet.dart';
import '../../features/common.dart';
import '../../features/wallet.dart';
import 'model.dart';
import 'battle.dart';
import 'trials.dart';
import '../../data/store.dart';
import '../../domain/time.dart';
part 'outpost.dart';

class Camp extends StatefulWidget {
  final Library l;
  final bool desktop;
  final bool sprint;
  const Camp(this.l, {super.key, this.desktop = false, this.sprint = false});
  @override
  State<Camp> createState() => _CampState();
}

class _CampState extends State<Camp> {
  void change(VoidCallback fn) => setState(fn);
  int hero = 0, map = 0, minutes = 5;
  late int tab = widget.sprint ? 1 : 0;
  bool buying = false;
  @override
  void initState() {
    super.initState();
    if (widget.desktop) minutes = 10;
  }

  @override
  void didUpdateWidget(Camp old) {
    super.didUpdateWidget(old);
    if (old.sprint != widget.sprint) tab = widget.sprint ? 1 : 0;
  }

  Timer? trial;
  @override
  void dispose() {
    trial?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l, n = l.waves.length, r = Report(l.waves);
    if (widget.desktop) return outpost(l, r, n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section('余烬远征   Lv.${r.level}'),
        SizedBox(
          height: 186,
          child: Battle(
            trial == null
                ? l.stage()
                : {
                    ...l.stage(),
                    'hero': hero,
                    'map': map,
                    'elapsed': 0,
                    'wave': 0,
                  },
          ),
        ),
        ExpansionTile(
          title: Text('营地 · $n 波 · ${r.iron} 铁屑'),
          subtitle: const Text('1 时分 / 分钟 · 选择职业和地图'),
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (int i = 0; i < 3; i++)
                  ChoiceChip(
                    label: Text(
                      n < [0, 30, 90][i]
                          ? '${classes[i]} · ${[0, 30, 90][i]} 波'
                          : classes[i],
                    ),
                    selected: hero == i,
                    onSelected: n < [0, 30, 90][i]
                        ? null
                        : (_) => setState(() => hero = i),
                  ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (int i = 0; i < 3; i++)
                  ChoiceChip(
                    label: Text(
                      n < [0, 30, 100][i]
                          ? '${lands[i]} · ${[0, 30, 100][i]} 波'
                          : lands[i],
                    ),
                    selected: map == i,
                    onSelected: n < [0, 30, 100][i]
                        ? null
                        : (_) => setState(() => map = i),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final m in [5, 10, 15, 30, 60])
                  ChoiceChip(
                    label: Text('$m 分钟'),
                    selected: minutes == m,
                    onSelected: (_) => setState(() => minutes = m),
                  ),
              ],
            ),
            Slider(
              min: 1,
              max: 240,
              divisions: 239,
              value: minutes.toDouble(),
              onChanged: (v) => setState(() => minutes = v.round()),
            ),
            Text('预计 $minutes 波 · ${foes[map][2]} × ${minutes ~/ 10}'),
            Wrap(
              children: [
                TextButton(
                  onPressed: () {
                    trial?.cancel();
                    setState(
                      () => trial = Timer(
                        const Duration(seconds: 10),
                        () => setState(() => trial = null),
                      ),
                    );
                  },
                  child: const Text('免费试演'),
                ),
                FilledButton(
                  onPressed: () => checkout(context, l, Kind.expedition, {
                    'hero': hero,
                    'map': map,
                    'minutes': minutes,
                  }),
                  child: Text('加入队列 · $minutes 时分'),
                ),
              ],
            ),
            for (final e in l.pending)
              ListTile(
                title: Text(
                  '${lands[e['payload']['map']]} · ${classes[e['payload']['hero']]}',
                ),
                subtitle: Text('至 ${stamp(l, endOf(e))}'),
                onTap: () => l.preference('watch', e['id']),
              ),
            ExpansionTile(
              title: Text('装备图鉴 · ${r.drops.toSet().length} / 27'),
              children: [
                Wrap(
                  children: [
                    for (int i = 0; i < 4; i++)
                      ChoiceChip(
                        label: Text(dyes[i]),
                        selected: (l.prefs['dye'] ?? 0) == i,
                        onSelected: r.iron < [0, 50, 150, 300][i]
                            ? null
                            : (_) => l.preference('dye', i),
                      ),
                  ],
                ),
                for (int i = 0; i < 27; i++)
                  ListTile(
                    title: Text(gearName(i)),
                    subtitle: Text(
                      '拥有 ${r.drops.where((g) => g == i).length} 件',
                    ),
                    selected: l.prefs['gear${i % 3}'] == i,
                    enabled: r.drops.contains(i),
                    onTap: () => l.preference('gear${i % 3}', i),
                  ),
              ],
            ),
            ExpansionTile(
              title: Text('战报 · ${r.xp} 经验'),
              children: [
                for (final e in l.orders.toList().reversed)
                  report(
                    Report(l.waves.where((w) => w['order'] == e['id'])),
                    l,
                    e['created'],
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget report(Report r, Library l, int at) => ListTile(
    title: Text(stamp(l, at)),
    subtitle: Text(
      '${r.waves.length} 波 · ${r.bosses} 首领 · ${r.xp} 经验 · ${r.iron} 铁屑\n${r.drops.map(gearName).join("、")}',
    ),
  );
}
