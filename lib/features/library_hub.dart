part of 'home.dart';

extension _Hub on _HomeState {
  Widget badge(String id, {bool full = false}) {
    final ms = l.saved.subjects[id] ?? 0;
    final n = mastery(ms);
    final color = const [
      muted,
      green,
      blue,
      Color(0xffcc9aff),
      Color(0xffffac6b),
      gold,
      Color(0xffff878d),
      Color(0xff76ffff),
    ][n];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xdb0e1824),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withAlpha(84)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.workspace_premium, size: 16, color: color),
          const SizedBox(width: 5),
          Text(
            'Lv.${n + 1}${full ? "  ${ranks[n]}" : ""}',
            style: digits.copyWith(color: color, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget masteryPanel(String id) {
    final ms = l.saved.subjects[id] ?? 0, n = mastery(ms);
    final target = n + 1 < steps.length ? steps[n + 1] : null;
    return _panel(
      '科目熟练度',
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            badge(id, full: true),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: target == null
                  ? 1
                  : (ms / hour - steps[n]) / (target - steps[n]),
              color: green,
              backgroundColor: _chrome,
            ),
            const SizedBox(height: 9),
            Text(
              target == null
                  ? '已达到最高熟练度'
                  : '距「${ranks[n + 1]}」还需 ${duration(target * hour - ms)}',
              style: const TextStyle(color: muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget banner(Json s) {
    final String id = s['id'];
    final ms = total(id),
        next = milestones.where((h) => h * hour > ms).firstOrNull;
    final color = accent(s['name']);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height <= 840 ? 210 : 248,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Cover(s, wide: true),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xff0b1522),
                    Color(0xc70b1522),
                    Color(0x130b1522),
                  ],
                  stops: [0, .4, .8],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        l.active?['subject'] == id
                            ? (l.running ? '正在学习' : '已暂停')
                            : ms == 0
                            ? '推荐开始'
                            : '最近学习',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(width: 14),
                      badge(id, full: true),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FractionallySizedBox(
                    widthFactor: .73,
                    child: Text(
                      s['name'],
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '累计 ${duration(ms)}${next == null ? "" : "    /    下一里程碑 $next 小时"}',
                    style: const TextStyle(color: Color(0xffd0deec)),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 285,
                    child: LinearProgressIndicator(
                      value: next == null ? 1 : ms / (next * hour),
                      color: color,
                      backgroundColor: Colors.white12,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      SizedBox(width: 144, height: 42, child: play(s)),
                      const SizedBox(width: 12),
                      TextButton(
                        onPressed: () => go(0, id),
                        child: const Text('科目详情  ›'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget weekly() {
    final days = [for (int i = -6; i <= 1; i++) midnight(l.zone, t, i)];
    final values = [
      for (int i = 0; i < 7; i++)
        l.preview.window(days[i], days[i + 1]) +
            (i == 6 ? l.since(days[i], t) : 0),
    ];
    final peak = values.fold<int>(minute, (a, b) => a > b ? a : b);
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '近 7 天学习',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            duration(values.reduce((a, b) => a + b)),
            style: digits.copyWith(fontSize: 24, color: blue),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: Tooltip(
                    message:
                        '${stamp(l, days[i], dateOnly: true)}  ${clock(values[i])}',
                    child: Column(
                      children: [
                        SizedBox(
                          height: 78,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: 16,
                              height: 3 + 75 * values[i] / peak,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: values[i] == 0
                                    ? Colors.white12
                                    : i == 6
                                    ? green
                                    : blue,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          i == 6
                              ? '今'
                              : "一二三四五六日"[calendarKey(l.zone, days[i]).weekday -
                                    1],
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const Divider(height: 32),
          _stat(
            Icons.workspace_premium,
            '学习等级',
            'Lv.${studyLevel(l.saved.total)}',
            color: gold,
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: l.saved.total % levelStep / levelStep,
            backgroundColor: _chrome,
            color: gold,
          ),
          const SizedBox(height: 8),
          Text(
            '距升级还需 ${duration(levelStep - l.saved.total % levelStep)}',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 10),
          MissionButton(l, summary: true),
          if (l.prefs['block'] != true)
            TextButton.icon(
              onPressed: () => go(1),
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: Text('游戏厅 · ${l.drops.length} 箱待开启'),
            ),
          const Divider(height: 18),
          Text(
            '最近导出  ${l.prefs['export'] == null ? '暂无' : stamp(l, l.prefs['export'], dateOnly: true)}',
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget hub(List<Json> rows) {
    final lead = rows.reduce(
      (a, b) => a['id'] == l.active?['subject']
          ? a
          : b['id'] == l.active?['subject'] ||
                (l.preview.last[b['id']] ?? 0) > (l.preview.last[a['id']] ?? 0)
          ? b
          : a,
    );
    return ListView(
      key: const PageStorageKey('hub'),
      padding: const EdgeInsets.symmetric(vertical: 10),
      children: [
        if (lead['archived'] != true) banner(lead),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Wrap(
            spacing: 34,
            runSpacing: 12,
            children: [
              _stat(
                Icons.access_time,
                '累计学习',
                duration(l.preview.total + l.extra(t)),
              ),
              _stat(
                Icons.today,
                '今天',
                duration(l.dayBase + l.since(l.today, t)),
                color: green,
              ),
              _stat(
                Icons.date_range_outlined,
                '近 14 天',
                duration(l.recentBase + l.since(l.fortnight, t)),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (c, b) {
            final shelf = Column(
              children: [
                Row(
                  children: [
                    Expanded(child: section('我的学习库  ·  ${rows.length}')),
                    DropdownButton<int>(
                      value: l.prefs['sort'] ?? 0,
                      items: [
                        for (final (i, name) in sorts.indexed)
                          DropdownMenuItem(value: i, child: Text(name)),
                      ],
                      onChanged: (v) => l.preference('sort', v),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (c, box) {
                    final cols = (box.maxWidth / 184)
                        .round()
                        .clamp(2, 9)
                        .clamp(1, rows.length);
                    final width = ((box.maxWidth - 14 * (cols - 1)) / cols)
                        .clamp(0.0, 226.0);
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 16,
                        children: [
                          for (final s in rows)
                            SizedBox(
                              width: width,
                              child: _Poster(
                                s,
                                badge(s['id']),
                                duration(total(s['id'])),
                                stamp(
                                  l,
                                  l.preview.last[s['id']],
                                  dateOnly: true,
                                ),
                                () => go(0, s['id']),
                                s['archived'] == true
                                    ? null
                                    : () =>
                                          l.active?['subject'] == s['id'] &&
                                              l.running
                                          ? command('paused')
                                          : command('running', s['id']),
                                l.active?['subject'] == s['id'] && l.running,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
            if (b.maxWidth < 760)
              return Column(
                children: [shelf, const SizedBox(height: 18), weekly()],
              );
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: shelf),
                const SizedBox(width: 22),
                SizedBox(width: 234, child: weekly()),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Poster extends StatefulWidget {
  final Json s;
  final Widget badge;
  final String time, date;
  final VoidCallback detail;
  final VoidCallback? start;
  final bool running;
  const _Poster(
    this.s,
    this.badge,
    this.time,
    this.date,
    this.detail,
    this.start,
    this.running,
  );
  @override
  State<_Poster> createState() => _PosterState();
}

class _PosterState extends State<_Poster> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final s = widget.s, color = accent(s['name']);
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: hover ? color : Colors.white10),
          boxShadow: ifShadow(color),
        ),
        child: Material(
          color: _surface,
          child: InkWell(
            onTap: widget.detail,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 2 / 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedScale(
                        scale: hover ? 1.055 : 1,
                        duration: const Duration(milliseconds: 230),
                        child: Cover(s),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xe608111d)],
                            stops: [.57, 1],
                          ),
                        ),
                      ),
                      Positioned(top: 10, left: 10, child: widget.badge),
                      if (s['favorite'] == true)
                        const Positioned(
                          top: 12,
                          right: 10,
                          child: Icon(Icons.star, color: gold, size: 19),
                        ),
                      Positioned(
                        left: 12,
                        right: 10,
                        bottom: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (s['cover'] == null)
                              Text(
                                palettes[subjectStyle(s['name'])].$2,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 10,
                                  letterSpacing: 1.8,
                                ),
                              ),
                            Text(
                              s['name'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              child: Text(
                                widget.time,
                                style: digits.copyWith(fontSize: 16),
                              ),
                            ),
                            Text(
                              widget.date,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (widget.start != null)
                        IconButton(
                          tooltip: widget.running ? '暂停' : '开始学习',
                          onPressed: widget.start,
                          icon: Icon(
                            widget.running ? Icons.pause : Icons.play_arrow,
                            color: color,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<BoxShadow> ifShadow(Color color) =>
      hover ? [BoxShadow(blurRadius: 14, color: color.withAlpha(48))] : [];
}
