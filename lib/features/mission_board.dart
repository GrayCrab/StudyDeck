import '../data/season_style.dart';
import 'season_art.dart';
import 'wardrobe.dart';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../data/library.dart';
import '../data/missions.dart';
import '../domain/missions.dart';
import '../domain/time.dart';
import 'common.dart';

class MissionButton extends StatefulWidget {
  final Library l;
  final bool compact, summary;
  const MissionButton(
    this.l, {
    this.compact = false,
    this.summary = false,
    super.key,
  });
  @override
  State<MissionButton> createState() => _ButtonState();
}

class _ButtonState extends State<MissionButton> {
  Json? snapshot;
  int? day;
  late Missions board;
  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    if (snapshot != l.prefs || day != l.today) {
      snapshot = l.prefs;
      day = l.today;
      board = l.missions;
    }
    void open() =>
        showDialog<void>(context: context, builder: (_) => MissionBoard(l));
    final ready = board.available;
    final icon = Icon(
      Icons.emoji_events_outlined,
      color: ready > 0 ? gold : blue,
    );
    if (widget.compact)
      return IconButton(
        tooltip: '任务与通行证 · $ready 项可领',
        onPressed: open,
        icon: icon,
      );
    if (!widget.summary)
      return TextButton.icon(
        onPressed: open,
        icon: icon,
        label: Text(ready > 0 ? '任务 · $ready 可领' : '任务与通行证'),
      );
    return Material(
      color: const Color(0xff172231),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  icon,
                  const SizedBox(width: 6),
                  const Expanded(child: Text('学习通行证')),
                  const Icon(Icons.chevron_right, size: 16),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '第 ${board.tier} 阶   ·   ${ready == 0 ? "查看任务" : "$ready 项可领"}',
                style: TextStyle(
                  color: ready == 0 ? muted : gold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MissionBoard extends StatefulWidget {
  final Library l;
  const MissionBoard(this.l, {super.key});
  @override
  State<MissionBoard> createState() => _BoardState();
}

class _BoardState extends State<MissionBoard> {
  Library get l => widget.l;
  bool weekly = false, busy = false;
  String? feedback;
  late final Timer timer;
  late int today;
  @override
  void initState() {
    super.initState();
    today = midnight(l.zone, l.now());
    timer = Timer.periodic(const Duration(seconds: 10), (_) {
      final day = midnight(l.zone, l.now());
      if (day != today)
        setState(() {
          today = day;
          feedback = null;
        });
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action, [Mission? mission]) async {
    if (busy) return;
    final before = l.drops.length;
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      await action();
      if (mission != null)
        feedback =
            '经验 +${mission.xp}${l.drops.length > before ? "    ·    已解锁限定外观与随机箱，前往赛季衣橱装备" : ""}';
    } catch (e) {
      feedback = e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: l,
    builder: (context, _) {
      final b = l.missions;
      final int d = l.prefs[weekly ? 'difficulty.week' : 'difficulty.day'] ?? 1;
      final tasks = weekly ? b.weekly : b.daily;
      final done = b.tier == passLimit;
      return Dialog(
        insetPadding: const EdgeInsets.all(18),
        backgroundColor: const Color(0xff131c28),
        child: SizedBox(
          width: 760,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '学习通行证',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${b.season}  赛季',
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: () => wardrobe(context, l),
                      icon: const Icon(Icons.palette_outlined),
                      label: const Text('赛季衣橱'),
                    ),
                    const CloseButton(),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      colors: [Color(0xff203d59), Color(0xff272b49)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 18,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            b.tier == 0 ? '赛季启程' : '第 ${b.tier} 阶',
                            style: digits.copyWith(color: gold, fontSize: 23),
                          ),
                          Text(
                            '${b.xp} 经验   ·   ${done ? "本月已满阶" : "再获 ${passStep - b.xp % passStep} 经验升阶"}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: done ? 1 : b.xp % passStep / passStep,
                        color: gold,
                        backgroundColor: Colors.black26,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (int i = 1; i <= passLimit; i++)
                            Expanded(
                              child: Tooltip(
                                message:
                                    '第 $i 阶 · ${i * passStep} 经验 · 随机箱 ×1 · ${rewards[i - 1].$2}',
                                child: InkWell(
                                  onTap: () => wardrobe(context, l, tier: i),
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                      color: i <= b.tier
                                          ? gold.withAlpha(35)
                                          : Colors.black26,
                                      border: Border.all(
                                        color: i == b.tier + 1
                                            ? blue
                                            : Colors.transparent,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(
                                          SeasonStyle(b.season, i).icon,
                                          size: 21,
                                          color: i <= b.tier
                                              ? SeasonStyle(b.season, i).tint
                                              : i == b.tier + 1
                                              ? blue
                                              : muted,
                                        ),
                                        Text('$i', style: digits),
                                        Text(
                                          rewards[i - 1].$2,
                                          style: const TextStyle(fontSize: 11),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        '每阶解锁 1 件限定外观和 1 个随机箱。点击阶位预览，已解锁外观跨月保留。',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final w in [false, true])
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    weekly = w;
                                    feedback = null;
                                  }),
                            child: Text(
                              w ? '每周挑战' : '每日任务',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: w == weekly ? blue : muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final (i, name) in difficulties.indexed)
                          ChoiceChip(
                            label: Text(name),
                            selected: i == d,
                            onSelected: busy
                                ? null
                                : (_) => run(() => l.difficulty(weekly, i)),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${weekly ? "每周一" : "每天"} 00:00 刷新 · ${l.zone.name}   /   经验 ×${d + 1}   /   已领任务切换难度后不可重复领取',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 8),
                for (final (i, m) in tasks.indexed)
                  Container(
                    margin: const EdgeInsets.only(top: 7),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: m.ready ? const Color(0xff1d3939) : panel,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          [
                            Icons.schedule,
                            weekly ? Icons.date_range : Icons.timer_outlined,
                            Icons.code,
                          ][i],
                          color: m.ready ? green : blue,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (m.received == null) ...[
                                const SizedBox(height: 7),
                                LinearProgressIndicator(
                                  value: (m.value / m.target).clamp(0.0, 1.0),
                                  color: m.ready ? green : blue,
                                  backgroundColor: Colors.black26,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${m.value} / ${m.target} ${m.unit}',
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ] else
                                Text(
                                  '已领取  +${m.received} 经验',
                                  style: const TextStyle(color: green),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        if (m.received != null)
                          const Icon(Icons.check_circle, color: green)
                        else if (m.ready)
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: green,
                              foregroundColor: const Color(0xff112331),
                            ),
                            onPressed: busy
                                ? null
                                : () =>
                                      run(() => l.claimMission(m, b.season), m),
                            child: Text('领取 +${m.xp}'),
                          )
                        else
                          Text(
                            '+${m.xp} 经验',
                            style: const TextStyle(color: gold),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                if (feedback != null)
                  Text(feedback!, style: const TextStyle(color: gold)),
                const Text(
                  '结束学习后计入有效时长。首次 AC 需在 ACM 页同步带有时间的记录。请在刷新前领取经验。',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
