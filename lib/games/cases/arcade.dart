part of 'shelf.dart';

const _ink = Color(0xff141b25),
    _steel = Color(0xff222e3e),
    _frost = Color(0xffdce9f6);
const _links = ['游戏主页', '窗边鱼塘', '余烬远征', '星轨补给站', '我的库存', '汰换合同', '收藏成就'];
const _icons = [
  Icons.grid_view_rounded,
  Icons.water,
  Icons.shield_outlined,
  Icons.auto_awesome,
  Icons.inventory_2_outlined,
  Icons.swap_horiz,
  Icons.emoji_events_outlined,
];

extension _Arcade on _ShelfState {
  Future<void> trade([String? id]) async {
    final e = await showDialog<Json>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TradeDialog(l, initial: id),
    );
    if (mounted && e != null) {
      update(() => inspected = null);
      await detail(e['payload'], e['id'], true);
    }
  }

  Widget arcade(List<Json> items, List<Json> filtered, int count, int opened) {
    final types = l.events
        .where(collectible)
        .map((e) => (e['payload']['box'], e['payload']['type']))
        .toSet();
    final scene = switch (page) {
      1 => widget.pondPage!(),
      2 => ListView(
        padding: const EdgeInsets.all(24),
        children: [widget.expedition!(sprint)],
      ),
      4 => collection(filtered),
      _ => ListView(
        key: ValueKey(page),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        children: [
          if (page == 0) ...[
            journeyCard(),
            if (l.drops.isNotEmpty && l.prefs['block'] != true)
              ListTile(
                leading: const Icon(Icons.auto_awesome, color: gold),
                title: Text('升级奖励 · ${l.drops.length} 箱待开启'),
                trailing: const Text(
                  '前往星轨补给站 ›',
                  style: TextStyle(color: blue),
                ),
                onTap: () => navigate(3),
              ),
            heading('游戏库', '03'),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 1; i <= 3; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == 3 ? 0 : 12),
                      child: sceneCard(i, types.length),
                    ),
                  ),
              ],
            ),
            heading(
              '最近获得',
              '${items.length} 件藏品',
              action: TextButton(
                onPressed: () => navigate(4),
                child: const Text('全部库存  →'),
              ),
            ),
            if (items.isEmpty)
              const Text(
                '暂无藏品，可在星轨补给站免费预览全部 36 款。',
                style: TextStyle(color: muted),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final e in items.reversed.take(6))
                    SizedBox(
                      width: 140,
                      child: card(
                        e['payload'],
                        () => detail(e['payload'], e['id']),
                        id: e['id'],
                      ),
                    ),
                ],
              ),
            if (opened < 30 && l.prefs['block'] != true) ...[
              heading('下一目标', '累计开箱'),
              if (opened < 5)
                progress('铜框', opened, 5)
              else if (opened < 15)
                progress('流光展台', opened, 15)
              else
                progress('星图陈列室', opened, 30),
            ],
          ] else if (page == 3)
            ...station(count)
          else
            ...achievements(opened, types),
        ],
      ),
    };
    return Row(
      children: [
        SizedBox(
          width: 184,
          child: Material(
            color: const Color(0xff202732),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                for (int i = 0; i < _links.length; i++) ...[
                  if (i == 1 || i == 4)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 0, 8),
                      child: Text(
                        i == 1 ? '游戏  /  03' : '藏品',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  InkWell(
                    onTap: () => i == 5 ? trade() : navigate(i),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: i == page ? const Color(0xff354e69) : null,
                        border: Border(
                          left: BorderSide(
                            width: 3,
                            color: i == page ? blue : Colors.transparent,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _icons[i],
                            size: 19,
                            color: i == page ? blue : muted,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _links[i],
                            style: TextStyle(
                              color: i == page ? Colors.white : _frost,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const Divider(height: 42),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '累计学习\n${(l.saved.total / hour).toStringAsFixed(1)} 小时',
                    style: const TextStyle(color: muted, height: 1.7),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Material(color: _ink, child: scene),
        ),
      ],
    );
  }

  Widget heading(String title, String note, {Widget? action}) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 12),
    child: Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: _frost,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            note,
            style: const TextStyle(color: muted, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?action,
      ],
    ),
  );
  Widget journeyCard() {
    final id = l.targetVisit;
    final complete = l.nextVisit == null;
    final progress = (l.saved.total / (gates[id] * minute)).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CustomPaint(
        painter: const _Orbit(0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      complete
                          ? '全境解锁    /    08'
                          : '学习目标    /    ${id + 1}  ·  08',
                      style: const TextStyle(
                        color: blue,
                        letterSpacing: 2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      prize(id),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      complete
                          ? '全部访客和赛道均已解锁 · ${refreshHint(l.saved.total)}'
                          : '累计学习 ${gates[id]} 分钟解锁    ·    ${distance(id, l.saved.total)}',
                      style: const TextStyle(color: _frost),
                    ),
                    const SizedBox(height: 9),
                    LinearProgressIndicator(
                      value: complete ? 1 : progress,
                      color: green,
                      backgroundColor: Colors.white12,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => navigate(1),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: Text('访客相册   ${l.photos} / 8'),
                        ),
                        TextButton(
                          onPressed: () => navigate(2, toSprint: true),
                          child: const Text('余烬冲刺'),
                        ),
                        TextButton(
                          onPressed: () => navigate(3),
                          child: const Text('进入补给站'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: CustomPaint(
                    size: const Size.square(172),
                    painter: VisitorArt(id),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget sceneCard(int i, int count) {
    final n = l.waves.length;
    final label = ['', '已抓拍 ${l.photos} / 8', '已完成 $n 波', '收集 $count / 36'][i];
    final cost = [
      '',
      '免费观赏',
      '1 时分 / 分钟',
      l.prefs['block'] == true ? '仅预览' : '$boxPrice 时分 / 箱',
    ][i];
    return _Hover(
      onTap: () => navigate(i),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 103,
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (i == 1)
                    IgnorePointer(child: widget.pondPreview!())
                  else if (i == 2)
                    Battle(l.stage(), caption: false)
                  else ...[
                    const CustomPaint(painter: _Orbit(0)),
                    Center(
                      child: CustomPaint(
                        size: const Size.square(96),
                        painter: Relic({
                          'box': 0,
                          'type': 9,
                          'wear': 0,
                          'pattern': 22,
                        }),
                      ),
                    ),
                  ],
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x990e1725)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 9,
                    child: Text(
                      _links[i],
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: _frost, fontSize: 13),
                ),
                Text(cost, style: const TextStyle(color: muted, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Iterable<Widget> achievements(
    int opened,
    Set<(dynamic, dynamic)> types,
  ) sync* {
    yield heading('收藏成就', '累计开启 $opened 箱  ·  收集 ${types.length} / 36 款');
    for (final goal in [(5, '铜框'), (15, '流光展台'), (30, '星图陈列室')]) {
      yield progress(goal.$2, opened, goal.$1);
    }
    yield heading('主题徽章', '收集 4、8、12 款时升阶');
    for (int i = 0; i < 3; i++) {
      final n = types.where((t) => t.$1 == i).length;
      yield progress('${boxes[i]}   ·   ${n ~/ 4} 阶', n, 12);
    }
  }

  Widget progress(String title, int n, int max) => Card(
    color: _steel,
    child: ListTile(
      leading: Icon(Icons.emoji_events, color: n >= max ? gold : muted),
      title: Text(title),
      subtitle: LinearProgressIndicator(value: (n / max).clamp(0, 1)),
      trailing: Text(n >= max ? '已达成' : '$n / $max', style: digits),
    ),
  );
}

class _Hover extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color accent;
  const _Hover({required this.child, this.onTap, this.accent = blue});
  @override
  State<_Hover> createState() => _HoverState();
}

class _HoverState extends State<_Hover> {
  bool over = false;
  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: over ? 1.018 : 1,
    duration: const Duration(milliseconds: 140),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        color: _steel,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: over ? widget.accent : Colors.white10),
        boxShadow: [
          if (over)
            BoxShadow(
              color: widget.accent.withValues(alpha: .18),
              blurRadius: 14,
            ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          onHover: (v) => setState(() => over = v),
          onTap: widget.onTap,
          child: widget.child,
        ),
      ),
    ),
  );
}

class _Orbit extends CustomPainter {
  final int box;
  const _Orbit(this.box);
  @override
  bool shouldRepaint(_Orbit old) => old.box != box;
  @override
  void paint(Canvas c, Size s) {
    final area = Offset.zero & s,
        center = Offset(s.width * .78, s.height * .5),
        rng = math.Random(304);
    final tint = const [
      Color(0xff27b6ac),
      Color(0xffe1844e),
      Color(0xff8061ee),
    ][box];
    final p = Paint()
      ..shader = RadialGradient(
        center: const Alignment(.56, 0),
        radius: .67,
        colors: [tint, const Color(0xff21375c), const Color(0xff101d32)],
      ).createShader(area);
    c.save();
    c.clipRect(area);
    c.drawRect(area, p);
    p.shader = null;
    for (int i = 0; i < s.width * .35; i++) {
      p.color = Colors.white.withValues(alpha: rng.nextDouble() * .65);
      c.drawCircle(
        Offset(rng.nextDouble() * s.width, rng.nextDouble() * s.height),
        rng.nextDouble() * 1.25,
        p,
      );
    }
    c.translate(center.dx, center.dy);
    c.rotate(-.32);
    p.style = PaintingStyle.stroke;
    for (int i = 0; i < 9; i++) {
      final r = s.height * (.36 + i * .083);
      p.color = Colors.white.withValues(alpha: i == 2 ? .55 : .16);
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 3.9, height: r * 1.45),
        p,
      );
    }
    c.restore();
  }
}
