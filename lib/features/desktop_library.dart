part of 'home.dart';

const _chrome = Color(0xff171b22),
    _rail = Color(0xff252a33),
    _surface = Color(0xff222a35);

extension _DesktopLibrary on _HomeState {
  static const defaultOrder = [0, 5, 1, 2, 4, 3];
  List<int> get navOrder {
    final saved = l.prefs['navOrder'];
    return {
      ...(saved is List
          ? saved.whereType<int>().where(defaultOrder.contains)
          : <int>[]),
      ...defaultOrder,
    }.toList();
  }

  Future<void> arrange() async {
    var order = navOrder;
    final result = await showDialog<List<int>>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) {
          void move(int i, int step) => refresh(() {
            final id = order.removeAt(i);
            order.insert(i + step, id);
          });
          return AlertDialog(
            title: const Text('调整导航顺序'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 326,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < order.length; i++)
                      Row(
                        children: [
                          Icon(icons[order[i]], color: blue),
                          const SizedBox(width: 14),
                          Expanded(child: Text(tabs[order[i]])),
                          IconButton(
                            tooltip: '上移${tabs[order[i]]}',
                            onPressed: i == 0 ? null : () => move(i, -1),
                            icon: const Icon(Icons.arrow_upward),
                          ),
                          IconButton(
                            tooltip: '下移${tabs[order[i]]}',
                            onPressed: i == order.length - 1
                                ? null
                                : () => move(i, 1),
                            icon: const Icon(Icons.arrow_downward),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => refresh(() => order = defaultOrder.toList()),
                child: const Text('恢复默认'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, order),
                child: const Text('保存顺序'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null && mounted)
      await attempt(context, () => l.preference('navOrder', result));
  }

  bool get deck =>
      Platform.isWindows &&
      l.prefs['desktopLibrary'] != false &&
      MediaQuery.sizeOf(context).width >= 840;

  SeasonStyle? get librarySkin => l.equipped(Slot.library);
  Color get chrome => librarySkin == null
      ? _chrome
      : Color.lerp(librarySkin!.shadow, Colors.black, .38)!;
  Widget _nav(int i) => InkWell(
    onTap: () => go(i),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      margin: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 3,
            color: tab == i ? (librarySkin?.tint ?? blue) : Colors.transparent,
          ),
        ),
      ),
      child: Text(
        tabs[i],
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: tab == i
              ? (librarySkin?.tint ?? blue)
              : const Color(0xffd5dbe2),
        ),
      ),
    ),
  );
  Widget _railPanel() {
    final rows = filtered;
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width * .2).clamp(218, 316),
      child: Material(
        color: librarySkin?.shadow ?? _rail,
        child: Column(
          children: [
            Material(
              color: const Color(0xff1c212a),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => go(0),
                      child: const Padding(
                        padding: EdgeInsets.all(14),
                        child: Text('库主页', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '封面网格',
                    onPressed: () => go(0),
                    icon: const Icon(Icons.grid_view_rounded, color: muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
              child: filters(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 14),
                children: [
                  for (final favorite in [true, false])
                    if (rows.any((s) => s['favorite'] == favorite)) ...[
                      InkWell(
                        onTap: () => toggleGroup(favorite),
                        child: Ink(
                          color: const Color(0xff2b3340),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _collapsed(favorite)
                                    ? Icons.keyboard_arrow_right
                                    : Icons.keyboard_arrow_down,
                                size: 16,
                                color: muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${favorite
                                    ? "收藏夹"
                                    : filter == 2
                                    ? "已归档"
                                    : "学习科目"}   (${rows.where((s) => s["favorite"] == favorite).length})',
                                style: const TextStyle(color: muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!_collapsed(favorite))
                        for (final s in rows.where(
                          (s) => s['favorite'] == favorite,
                        ))
                          Material(
                            color: selected == s['id'] && tab == 0
                                ? const Color(0xff40526c)
                                : Colors.transparent,
                            child: InkWell(
                              onTap: () => go(0, s['id']),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(20, 5, 8, 5),
                                child: Row(
                                  children: [
                                    SizedBox.square(
                                      dimension: 23,
                                      child: ClipRect(
                                        child: FittedBox(
                                          fit: BoxFit.cover,
                                          child: SizedBox(
                                            width: 76,
                                            height: 96,
                                            child: Cover(s),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        s['name'],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: l.active?['subject'] == s['id']
                                              ? green
                                              : selected == s['id']
                                              ? Colors.white
                                              : const Color(0xffc1c9d5),
                                        ),
                                      ),
                                    ),
                                    if (l.active?['subject'] == s['id'])
                                      Icon(
                                        l.running
                                            ? Icons.equalizer
                                            : Icons.pause,
                                        size: 16,
                                        color: green,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    ],
                  if (rows.isEmpty)
                    TextButton(
                      onPressed: () {
                        search.clear();
                        filter = 0;
                        go(0);
                      },
                      child: const Text('清空筛选'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _collapsed(bool favorite) =>
      collapsedGroups.contains(favorite) && search.text.isEmpty;
  Widget _desktop(Widget page) => Scaffold(
    backgroundColor: librarySkin == null
        ? const Color(0xff1b2028)
        : Color.lerp(librarySkin!.shadow, Colors.black, .2),
    body: Column(
      children: [
        Material(
          color: chrome,
          child: SizedBox(
            height: 66,
            child: Row(
              children: [
                const SizedBox(width: 18),
                Icon(
                  Icons.layers_rounded,
                  color: librarySkin?.tint ?? blue,
                  size: 30,
                ),
                const SizedBox(width: 9),
                const Text(
                  'StudyDeck',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
                const SizedBox(width: 16),
                IconButton(
                  tooltip: '返回学习库',
                  onPressed: () => go(0),
                  icon: const Icon(Icons.arrow_back, color: muted),
                ),
                Expanded(
                  flex: 5,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(children: [for (final i in navOrder) _nav(i)]),
                    ),
                  ),
                ),
                MissionButton(
                  l,
                  compact: MediaQuery.sizeOf(context).width < 1100,
                ),
                IconButton(
                  tooltip: '调整导航顺序',
                  onPressed: arrange,
                  icon: const Icon(Icons.swap_horiz, color: muted),
                ),
                Flexible(
                  fit: FlexFit.loose,
                  flex: 1,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: walletButton(context, l),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),
        ),
        if (l.suspect)
          const Text('设备时间变化，请核对记录', style: TextStyle(color: gold)),
        Expanded(
          child: tab == 1 || tab == 4 || tab == 5
              ? page
              : Row(
                  children: [
                    _railPanel(),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: KeyedSubtree(
                          key: ValueKey((tab, selected)),
                          child: tab == 0 && selected != null
                              ? page
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 8,
                                  ),
                                  child: page,
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        Material(
          color: chrome,
          child: Row(
            children: [
              TextButton.icon(
                onPressed: () => subjectEditor(context, l),
                icon: const Icon(Icons.add_box, size: 19),
                label: const Text('添加科目'),
              ),
              if (l.active != null)
                Expanded(child: bar())
              else ...[
                const Spacer(),
                Text(
                  '今日  ${clock(l.dayBase + l.since(l.today, t))}     ·     累计  ${duration(l.preview.total)}',
                  style: digits.copyWith(color: muted),
                ),
                const Spacer(),
              ],
              TextButton.icon(
                onPressed: () => go(3),
                icon: const Icon(Icons.desktop_windows, size: 17),
                label: const Text('游戏库模式'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _stat(
    IconData icon,
    String title,
    String value, {
    Color color = Colors.white,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: muted, size: 22),
      const SizedBox(width: 9),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: muted, fontSize: 12)),
          Text(value, style: digits.copyWith(fontSize: 16, color: color)),
        ],
      ),
    ],
  );
  Widget _panel(String label, Widget body, {Widget? action}) => Material(
    color: _surface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 44,
          color: const Color(0xff2c3746),
          padding: const EdgeInsets.only(left: 16, right: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ?action,
            ],
          ),
        ),
        body,
      ],
    ),
  );
  Widget _profile(
    Json s,
    int ms,
    int? next,
    List<Json> history,
    Widget controls,
  ) {
    final String id = s['id'];
    final last = l.running && l.active?['subject'] == id
        ? t
        : l.preview.last[id];
    final count = milestones.where((h) => h * hour <= ms).length;
    final totalLabel = ms == 0 ? '尚未学习' : duration(ms);
    final progress = _panel(
      '学习成就',
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.workspace_premium, color: gold, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    next == null ? '全部达成' : '下一里程碑   $next 小时',
                    style: const TextStyle(color: gold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: next == null ? 1 : ms / (next * hour),
              minHeight: 5,
              color: blue,
              backgroundColor: _chrome,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final h in milestones)
                  Tooltip(
                    message: '$h 小时',
                    child: Icon(
                      Icons.shield_rounded,
                      size: 18,
                      color: ms >= h * hour ? gold : const Color(0xff495463),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    final feed = _panel(
      '学习动态',
      Column(
        children: [
          if (history.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('尚无已结束的学习记录', style: TextStyle(color: muted)),
            ),
          for (final v in history.take(10))
            ListTile(
              onTap: () => go(2, id),
              leading: const Icon(Icons.schedule, color: blue),
              title: Text(stamp(l, v['start'])),
              subtitle: v['note'] == ''
                  ? null
                  : Text(
                      v['note'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
              trailing: Text(
                clock(l.saved.sessions[v['id']] ?? 0),
                style: digits.copyWith(color: blue),
              ),
            ),
        ],
      ),
      action: TextButton(onPressed: () => go(2, id), child: const Text('查看全部')),
    );
    return LayoutBuilder(
      builder: (c, b) {
        final wide = b.maxWidth >= 810;
        final extra = Column(
          children: [
            masteryPanel(id),
            const SizedBox(height: 14),
            progress,
            if (l.prefs['hide'] != true) ...[
              const SizedBox(height: 14),
              Material(color: _surface, child: companionPanel()),
            ],
          ],
        );
        return ListView(
          key: PageStorageKey('profile-$id'),
          children: [
            SizedBox(
              height: (b.maxWidth * .25).clamp(190, 360),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Cover(s, wide: true),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xda0b1623), Colors.transparent],
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0x15000000),
                          Color(0xc9121822),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 26,
                    right: 28,
                    bottom: 24,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s['archived'] == true
                              ? '已归档'
                              : l.active?['subject'] == id
                              ? (l.running ? '正在学习' : '已暂停')
                              : '学习库   /   科目详情',
                          style: const TextStyle(
                            color: Colors.white70,
                            letterSpacing: 1.6,
                          ),
                        ),
                        Text(
                          s['name'],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: wide ? 40 : 30,
                            fontWeight: FontWeight.w800,
                            shadows: const [Shadow(blurRadius: 10)],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.lerp(_surface, accent(s['name']), .18)!,
                    _surface,
                  ],
                ),
              ),
              child: Wrap(
                spacing: wide ? 26 : 16,
                runSpacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (s['archived'] != true)
                    SizedBox(width: 154, height: 52, child: play(s))
                  else
                    OutlinedButton(
                      onPressed: () => attempt(
                        context,
                        () => l.saveSubject({...s, 'archived': false}),
                      ),
                      child: const Text('恢复科目'),
                    ),
                  InkWell(
                    onTap: () => message(context, clock(ms)),
                    child: _stat(
                      Icons.schedule,
                      '累计学习',
                      totalLabel,
                      color: blue,
                    ),
                  ),
                  _stat(
                    Icons.date_range_outlined,
                    '最后学习',
                    last == null ? '尚未学习' : stamp(l, last, dateOnly: true),
                  ),
                  _stat(
                    Icons.emoji_events_outlined,
                    '成就',
                    '$count / ${milestones.length}',
                    color: gold,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '近 14 天   ${duration(recent(id))}',
                    style: const TextStyle(color: muted),
                  ),
                  TextButton.icon(
                    onPressed: () => manageResources(context, l, id),
                    icon: const Icon(Icons.folder_open, size: 18),
                    label: Text('学习资源 · ${resources(l, id).length}'),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton.icon(
                        onPressed: () => attempt(context, bridge.open),
                        icon: const Icon(
                          Icons.picture_in_picture_alt,
                          size: 18,
                        ),
                        label: const Text('放在桌边'),
                      ),
                      controls,
                    ],
                  ),
                ],
              ),
            ),
            if (s['intro'] != '')
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Text(s['intro']),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: feed),
                        const SizedBox(width: 16),
                        SizedBox(width: 314, child: extra),
                      ],
                    )
                  : Column(children: [extra, const SizedBox(height: 14), feed]),
            ),
          ],
        );
      },
    );
  }
}
