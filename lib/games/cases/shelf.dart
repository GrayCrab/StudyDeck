import 'trade.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../data/library.dart';
import '../../data/store.dart';
import '../../domain/drop.dart';
import '../../domain/time.dart';
import '../../domain/wallet.dart';
import '../../features/common.dart';
import '../../features/wallet.dart';
import 'catalog.dart';
import 'art.dart';
import 'dart:math' as math;
import '../expedition/battle.dart';
import '../journey.dart';
import '../aquarium/visitors.dart' show VisitorArt;
import '../../data/expeditions.dart';

part 'arcade.dart';
part 'collection.dart';

class Shelf extends StatefulWidget {
  final Library l;
  final Widget Function()? pondPage, pondPreview;
  final Widget Function(bool)? expedition;
  const Shelf(
    this.l, {
    super.key,
    this.pondPage,
    this.expedition,
    this.pondPreview,
  });
  @override
  State<Shelf> createState() => _ShelfState();
}

class _ShelfState extends State<Shelf> {
  Library get l => widget.l;
  void update(VoidCallback change) => setState(change);
  int page = 0;
  bool sprint = false;
  String query = '', sort = '最新获得';
  String? inspected;
  bool displayOnly = false;
  bool get desktop => widget.pondPage != null;
  void navigate(int next, {bool toSprint = false}) => setState(() {
    sprint = toSprint;
    page = next;
    inspected = null;
  });
  int box = 0, filter = -1, group = -1;
  bool favorite = false, busy = false, reverse = true;
  String? condition;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = inventory(l.events)
          .where((e) => e['id'] == l.prefs['unseen'] && collectible(e))
          .firstOrNull;
      if (pending != null) detail(pending['payload'], pending['id'], true);
    });
  }

  List<String> list(String key) => List<String>.from(l.prefs[key] ?? []);
  Future<void> toggle(String id, String key) async {
    final values = list(key);
    if (!values.remove(id)) {
      if (key == 'display' && values.length >= 3) {
        message(context, '请先从展示柜移除一件');
        return;
      }
      values.add(id);
    }
    await l.preference(key, values);
  }

  Future<void> detail(Json p, [String? id, bool fresh = false]) async {
    if (desktop) {
      await showRelic(p, id, fresh);
      if (id != null && l.prefs['unseen'] == id)
        await l.preference('unseen', null);
      return;
    }
    double angle = 0;
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text('${fresh ? '新品 · ' : ''}${itemName(p)}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.rotate(
                angle: angle,
                child: CustomPaint(
                  size: const Size(170, 170),
                  painter: Relic(p),
                ),
              ),
              Slider(
                value: angle,
                max: 6.28,
                onChanged: (v) => set(() => angle = v),
              ),
              Text(attributes(p)),
              if (id != null)
                SelectableText('#$id', style: const TextStyle(fontSize: 11)),
            ],
          ),
          actions: [
            if (id != null) ...[
              for (final pair in [('fav', '收藏'), ('display', '设为展示')])
                TextButton(
                  onPressed: () async {
                    await toggle(id, pair.$1);
                    if (c.mounted) set(() {});
                  },
                  child: Text(
                    list(pair.$1).contains(id) ? '取消${pair.$2}' : pair.$2,
                  ),
                ),
            ],
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('返回箱架'),
            ),
          ],
        ),
      ),
    );
    if (id != null && l.prefs['unseen'] == id)
      await l.preference('unseen', null);
  }

  Future<void> chime() async {
    try {
      final data = await rootBundle.load('assets/games/cases/chime.wav');
      await const MethodChannel('studydeck/sound').invokeMethod(
        'play',
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } on PlatformException {
      await SystemSound.play(SystemSoundType.click);
    }
  }

  Future<void> open({LevelDrop? gift}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      Json? e;
      if (gift == null) {
        e = await checkout(context, l, Kind.box, {'box': box});
      } else {
        if (!await confirm(
              context,
              '开启${boxes[gift.theme(l.device)]}',
              '${gift.label} 升级奖励 · 免费开启 1 箱，不扣时分。',
            ) ||
            !mounted)
          return;
        if (!await attempt(context, () async {
          e = await l.buy(gift.order(l.device));
        }))
          return;
      }
      if (e == null || !mounted) return;
      final p = e!['payload'];
      if (l.prefs['mute'] != true) chime();
      if (l.prefs['eco'] != true)
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (c) => Reel(p, l.prefs['mute'] == true),
        );
      if (mounted) await detail(p, e!['id'], true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget row(Json e) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      InkWell(
        onTap: () => detail(e['payload'], e['id']),
        child: tile(e['payload']),
      ),
      Text(
        wear(wearValue(e['payload'])),
        style: const TextStyle(fontSize: 12, color: muted),
      ),
      Text(decimal(wearValue(e['payload'])), style: digits),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final opened = l.events.where((e) => e['kind'] == 'box').length;
    final items = inventory(l.events)
      ..sort((a, b) => a['created'].compareTo(b['created']));
    final count = l.events
        .where(collectible)
        .where((e) => e['payload']['box'] == box)
        .map((e) => e['payload']['type'])
        .toSet()
        .length;
    final favorites = list('fav').toSet(), display = list('display').toSet();
    final filtered = items.where((e) {
      final p = e['payload'];
      return (group < 0 || group == p['box']) &&
          (filter < 0 || filter == quality(p['type'])) &&
          (condition == null || condition == wear(wearValue(p))) &&
          (!desktop || !displayOnly || display.contains(e['id'])) &&
          (!favorite || favorites.contains(e['id']));
    });
    if (desktop) return arcade(items, filtered.toList(), count, opened);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section('星轨补给站'),
        ListTile(
          leading: const Icon(Icons.swap_vert, color: blue),
          title: const Text('汰换合同'),
          subtitle: const Text('同级 10 换 1 · 典藏 5 换特别'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final e = await showDialog<Json>(
              context: context,
              barrierDismissible: false,
              builder: (_) => TradeDialog(l),
            );
            if (mounted && e != null) await detail(e['payload'], e['id'], true);
          },
        ),
        if (list('display').isEmpty)
          SizedBox(
            height: 124,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final i in [0, 4, 7, 9, 11]) preview(i),
              ],
            ),
          ),
        if (list('display').isNotEmpty)
          Wrap(
            children: [
              for (final e in items)
                if (list('display').contains(e['id'])) row(e),
            ],
          ),
        ExpansionTile(
          title: Text('箱架 · ${items.length} 件藏品'),
          subtitle: const Text('每箱 $boxPrice 时分 · 点击图案可旋转预览'),
          children: [
            Wrap(
              spacing: 4,
              children: [
                for (int i = 0; i < 3; i++)
                  ChoiceChip(
                    label: Text(boxes[i]),
                    selected: box == i,
                    onSelected: (_) => setState(() => box = i),
                  ),
              ],
            ),
            Text(
              '已收集 $count / 12   徽章 ${[4, 8, 12].where((v) => count >= v).length} 阶',
            ),
            for (int i = 0; i < 5; i++)
              Column(
                children: [
                  Text(
                    '${rarity[i]}  ${odds[i]} · 单款 ${single[i]}',
                    style: TextStyle(color: colors[i]),
                  ),
                  Wrap(
                    children: [
                      for (int j = offsets[i]; j < offsets[i + 1]; j++)
                        preview(j),
                    ],
                  ),
                ],
              ),
            const Text('每次独立抽取，无保底。磨损按截断正态分布抽取，中心 0.21，标准差 0.145。纹样均匀随机。'),
            if (l.prefs['block'] != true)
              FilledButton(
                onPressed: busy ? null : open,
                child: const Text('开启一箱 · $boxPrice 时分'),
              ),
            SwitchListTile(
              value: l.prefs['block'] == true,
              onChanged: (v) => l.preference('block', v),
              title: const Text('隐藏开箱入口'),
            ),
            SwitchListTile(
              value: l.prefs['mute'] == true,
              onChanged: (v) => l.preference('mute', v),
              title: const Text('静音'),
            ),
          ],
        ),
        ExpansionTile(
          title: const Text('永久库存与展柜'),
          subtitle: Text(
            items.isEmpty
                ? '暂无藏品'
                : '最近获得 · ${itemName(items.last['payload'])}',
          ),
          children: [
            for (final pair in [(5, '铜框'), (15, '流光展台'), (30, '星图陈列室')])
              Text(
                '${pair.$2} · ${opened >= pair.$1 ? '已解锁' : '${pair.$1} 箱'}',
              ),
            Wrap(
              spacing: 6,
              children: [
                for (int i = 0; i < 3; i++)
                  FilterChip(
                    label: Text(boxes[i]),
                    selected: group == i,
                    onSelected: (v) => setState(() => group = v ? i : -1),
                  ),
                for (int i = 0; i < 5; i++)
                  FilterChip(
                    label: Text(rarity[i]),
                    selected: filter == i,
                    onSelected: (v) => setState(() => filter = v ? i : -1),
                  ),
                for (final w in conditions)
                  FilterChip(
                    label: Text(w),
                    selected: condition == w,
                    onSelected: (v) => setState(() => condition = v ? w : null),
                  ),
                FilterChip(
                  label: const Text('仅收藏'),
                  selected: favorite,
                  onSelected: (v) => setState(() => favorite = v),
                ),
                FilterChip(
                  label: const Text('最新优先'),
                  selected: reverse,
                  onSelected: (v) => setState(() => reverse = v),
                ),
              ],
            ),
            Wrap(
              children: [
                for (final e in reverse ? filtered.toList().reversed : filtered)
                  row(e),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget preview(int i) {
    final p = {'box': box, 'type': i, 'pattern': i * 37, 'wear': 0};
    return InkWell(onTap: () => detail(p), child: tile(p));
  }
}
