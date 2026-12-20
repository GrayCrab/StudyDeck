import '../data/season_style.dart';
import 'season_art.dart';
import '../games/cases/rules.dart';
import 'dart:async';
import 'resources.dart';
import 'mission_board.dart';
import 'subject_art.dart';
import '../domain/activity.dart';
import '../domain/mastery.dart';
import 'dart:io';

import 'companion.dart';
import 'focus_mode.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/library.dart';
import '../domain/time.dart';
import '../games/aquarium/pond.dart';
import '../games/aquarium/safari.dart';
import '../games/journey.dart';
import 'common.dart';
import 'cover.dart';
import 'history.dart';
import 'profile.dart';
import 'hero.dart';
import '../games/cases/art.dart';
import 'transfer.dart';
import '../games/cases/shelf.dart';
import '../games/expedition/camp.dart';
import '../games/expedition/battle.dart';
import '../data/expeditions.dart';
import 'wallet.dart';
import '../data/store.dart';

part 'desktop_library.dart';
part 'library_hub.dart';

final libraryProvider = Provider<Library>((ref) => throw UnimplementedError());
const tabs = ['学习库', '游戏厅', '记录', '设置', '个人主页', 'ACM'];
const icons = [
  Icons.auto_stories_outlined,
  Icons.sports_esports_outlined,
  Icons.history,
  Icons.tune,
  Icons.person_outline,
  Icons.code,
];
const sorts = ['最近学习', '总时长', '近 14 天', '添加时间'];

class Home extends ConsumerStatefulWidget {
  final StudyClock timer;
  const Home(this.timer, {super.key});
  @override
  ConsumerState<Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<Home> with WidgetsBindingObserver {
  late final Library l;
  late Timer tick;
  late final CompanionBridge bridge;
  String? focusSession;
  bool showIntro = false;
  void enterFocus({bool intro = false}) => setState(() {
    focusSession = l.active?['id'];
    showIntro = intro;
  });
  List<int> get fish => [
    for (final i in fishColors.keys)
      if ((i == 0 || l.owned.contains(unlocks[i])) &&
          (l.prefs['fish'] == null || l.prefs['fish'].contains(i)))
        i,
  ];
  Json snapshot() => {
    'title': l.active == null ? '窗边鱼塘' : l.name(l.active!['subject']),
    'clock': clock(l.elapsed(t)),
    'ms': l.preview.total + l.extra(t),
    'eco': l.prefs['eco'] == true,
    'fish': fish,
    'decor': l.decorations,
    if (Platform.isWindows) 'visitor': l.visitor,
    'light': l.prefs['light'] ?? 0,
    if (l.prefs['battle'] == true) 'stage': l.stage(),
  };
  final search = TextEditingController();
  final collapsedGroups = <bool>{};
  void toggleGroup(bool favorite) => setState(() {
    if (!collapsedGroups.add(favorite)) collapsedGroups.remove(favorite);
  });
  int tab = 0, filter = 0;
  String? selected;
  int get t => l.now();
  bool visible = true;
  int reminded = 0;
  @override
  void initState() {
    super.initState();
    l = ref.read(libraryProvider);
    l.addListener(update);
    WidgetsBinding.instance.addObserver(this);
    bridge = CompanionBridge(snapshot);
    l.settle();
    var checked = l.now();
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (l.orders.any(
        (e) =>
            e['payload']['start'] <= t &&
            e['payload']['start'] + e['cost'] * minute >= checked,
      )) {
        l.settle();
        if (tab == 1 || l.prefs['battle'] == true) update();
      }
      checked = t;
      if (bridge.showing && (l.active != null || l.prefs['battle'] == true))
        bridge.send();
      if (!visible) return;
      if (midnight(l.zone, t) != l.today) {
        l.cacheWindows(t);
        update();
      }
      if (l.active != null) {
        l.suspect = widget.timer.suspect;
        update();
        if (l.running &&
            t - (l.active!['parts'].last['start'] as int) > 4 * hour &&
            t - reminded > 4 * hour) {
          reminded = t;
          reminder();
        }
      }
    });
  }

  void update() {
    if (mounted) setState(() {});
    if (l.active == null) bridge.send();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    visible =
        state == AppLifecycleState.resumed ||
        (Platform.isWindows && state == AppLifecycleState.inactive);
    if (visible) {
      widget.timer.resume();
      l.write(() async {}).then((_) => l.settle());
    }
  }

  Future<void> reminder() async {
    final id = l.active?['id'];
    final answer = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('仍在学习吗？'),
        actions: [
          for (int i = 0; i < 3; i++)
            TextButton(
              onPressed: () => Navigator.pop(c, i),
              child: Text(['继续', '现在结束', '指定结束时间'][i]),
            ),
        ],
      ),
    );
    if (!mounted || answer == null || answer == 0 || l.active?['id'] != id)
      return;
    final end = answer == 2 ? await pickTime(context, l, t) : null;
    if (mounted && (answer == 1 || end != null))
      await attempt(context, () => l.timer('done', expected: id, until: end));
  }

  @override
  void dispose() {
    tick.cancel();
    bridge.dispose();
    l.removeListener(update);
    WidgetsBinding.instance.removeObserver(this);
    search.dispose();
    super.dispose();
  }

  void go(int index, [String? id]) => setState(() {
    tab = index;
    selected = id;
  });
  Future<void> command(String action, [String? id]) async {
    final old = l.active;
    if (old != null &&
        id != null &&
        old['subject'] != id &&
        !await confirm(
          context,
          '切换学习科目',
          '结束 ${l.name(old['subject'])} 并开始 ${l.name(id)}？',
        ))
      return;
    if (!mounted) return;
    final before = l.saved.total;
    final oldLevel = l.highest('study');
    if (!await attempt(
          context,
          () => l.timer(action, id: id, expected: old?['id']),
        ) ||
        !mounted)
      return;
    if (old != null && l.active?['id'] != old['id']) {
      final summary = [
        '本次 +${clock(l.saved.total - before)}',
        if (Platform.isWindows && l.highest('study') > oldLevel)
          '星轨补给站 · 升级箱 +${l.highest("study") - oldLevel}',
        '累计 ${duration(l.saved.subjects[old['subject']] ?? 0)}',
        ...l.news,
        if (deck && challenge(before) < challenge(l.saved.total)) '冲刺挑战布局已更新',
        if (Platform.isWindows)
          for (final i in visitIds.skip(1))
            if (l.news.contains(unlocks[gates[i]])) '游戏厅解锁 ${prize(i)}',
        if (unlocks.keys.any((m) => m * minute > l.saved.total))
          '下一目标 ${unlocks.entries.firstWhere((e) => e.key * minute > l.saved.total).value}',
      ].join(' · ');
      if (Platform.isWindows) {
        celebrate(context, l, before, summary, () => go(4));
      } else {
        message(context, summary);
      }
    }
    if (id != null) go(0, id);
    if (Platform.isWindows &&
        action == 'running' &&
        id != null &&
        old?['id'] != l.active?['id']) {
      for (final entry in resources(l, id).where((r) => r['auto'] == true)) {
        if (!mounted || l.active?['subject'] != id) return;
        await attempt(context, () => openResource(entry['target']));
      }
      if (!mounted || l.active?['subject'] != id) return;
    }
    if (Platform.isWindows &&
        action == 'running' &&
        l.active != null &&
        old?['id'] != l.active!['id'] &&
        l.prefs['autoFocus'] != false) {
      enterFocus(intro: true);
    }
  }

  int total(String id) => (l.preview.subjects[id] ?? 0) + l.extra(t, id);
  int recent(String id) => (l.recent[id] ?? 0) + l.since(l.fortnight, t, id);
  List<Json> get filtered {
    final rows = l.subjects
        .where(
          (s) =>
              (s['archived'] == true) == (filter == 2) &&
              (filter != 1 || s['favorite'] == true) &&
              s['name'].toLowerCase().contains(search.text.toLowerCase()),
        )
        .toList();
    final sort = l.prefs['sort'] ?? 0;
    int rank(Json s) => s['id'] == l.active?['subject']
        ? 2
        : s['favorite'] == true
        ? 1
        : 0;
    int score(Json s) => switch (sort) {
      1 => total(s['id']),
      2 => recent(s['id']),
      3 => s['created'] as int,
      _ => l.preview.last[s['id']] ?? 0,
    };
    rows.sort(
      (a, b) =>
          rank(a) != rank(b) ? rank(b) - rank(a) : score(b).compareTo(score(a)),
    );
    return rows;
  }

  Widget filters() => Column(
    children: [
      TextField(
        controller: search,
        onChanged: (_) => update(),
        decoration: InputDecoration(
          hintText: '搜索科目',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: search.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    search.clear();
                    update();
                  },
                ),
        ),
      ),
      Row(
        children: [
          for (int i = 0; i < 3; i++)
            Expanded(
              child: TextButton(
                onPressed: () => setState(() {
                  filter = i;
                  go(0);
                }),
                child: Text(
                  ['全部', '收藏', '归档'][i],
                  style: TextStyle(color: i == filter ? blue : muted),
                ),
              ),
            ),
        ],
      ),
    ],
  );
  Widget sidebar() => Container(
    width: 242,
    padding: const EdgeInsets.all(14),
    child: ListView(
      children: [
        const ListTile(
          leading: Icon(Icons.layers, color: blue, size: 30),
          title: Text(
            'StudyDeck',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ),
        for (int i = 0; i < (Platform.isWindows ? 6 : 4); i++)
          ListTile(
            selected: tab == i && selected == null,
            selectedTileColor: panel,
            leading: Icon(icons[i]),
            title: Text(tabs[i]),
            onTap: () => go(i),
          ),
        const Divider(height: 32),
        for (final e
            in inventory(l.events)
                .where(
                  (e) =>
                      collectible(e) &&
                      (l.prefs['display'] ?? []).contains(e['id']),
                )
                .take(1))
          Center(child: tile(e['payload'])),
        filters(),
        for (final s in filtered)
          ListTile(
            selected: s['id'] == selected,
            leading: SizedBox(width: 26, height: 39, child: Cover(s)),
            title: Text(
              s['name'],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => go(0, s['id']),
          ),
      ],
    ),
  );
  Widget play(Json s) {
    final mine = l.active?['subject'] == s['id'];
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        textStyle: deck
            ? Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              )
            : null,
        shape: deck
            ? const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(3)),
              )
            : null,
        backgroundColor: mine
            ? blue
            : deck
            ? librarySkin?.tint ?? const Color(0xff48cb57)
            : green,
        foregroundColor: const Color(0xff112331),
      ),
      onPressed: () =>
          mine && l.running ? command('paused') : command('running', s['id']),
      icon: Icon(mine && l.running ? Icons.pause : Icons.play_arrow),
      label: Text(mine ? (l.running ? '暂停' : '继续') : '开始学习'),
    );
  }

  Widget card(Json s) {
    final id = s['id'];
    return Material(
      color: panel,
      elevation: 3,
      borderRadius: BorderRadius.circular(9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => go(0, id),
        hoverColor: blue.withAlpha(30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Cover(s),
                  if (s['favorite'] == true)
                    const Positioned(
                      top: 10,
                      right: 10,
                      child: Icon(Icons.star, color: gold),
                    ),
                  if (l.active?['subject'] == id)
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Chip(label: Text(l.running ? '正在学习' : '已暂停')),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s['name'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  FittedBox(
                    child: Text(
                      duration(total(id)),
                      style: digits.copyWith(color: blue, fontSize: 19),
                    ),
                  ),
                  Text(
                    stamp(l, l.preview.last[id]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: s['archived'] == true
                        ? TextButton(
                            onPressed: () => attempt(
                              context,
                              () => l.saveSubject({...s, 'archived': false}),
                            ),
                            child: const Text('恢复'),
                          )
                        : FittedBox(fit: BoxFit.scaleDown, child: play(s)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget grid(bool desktop) {
    final rows = filtered;
    if (deck && rows.isNotEmpty) return hub(rows);
    return ListView(
      key: const PageStorageKey('library'),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            section('我的学习库'),
            if (!deck) walletButton(context, l),
            if (!deck)
              FilledButton.icon(
                onPressed: () => subjectEditor(context, l),
                icon: const Icon(Icons.add),
                label: const Text('添加科目'),
              ),
          ],
        ),
        if (!desktop) filters(),
        Wrap(
          spacing: 28,
          runSpacing: 8,
          children: [
            metric(context, '累计学习', l.preview.total + l.extra(t)),
            metric(context, '今天', l.dayBase + l.since(l.today, t)),
            metric(context, '近 14 天', l.recentBase + l.since(l.fortnight, t)),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '最近导出  ${l.prefs['export'] == null ? '暂无' : stamp(l, l.prefs['export'])}',
          style: const TextStyle(color: muted),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${rows.length} 门科目'),
            DropdownButton<int>(
              value: l.prefs['sort'] ?? 0,
              items: [
                for (int i = 0; i < 4; i++)
                  DropdownMenuItem(value: i, child: Text(sorts[i])),
              ],
              onChanged: (v) => l.preference('sort', v),
            ),
          ],
        ),
        if (l.subjects.isEmpty)
          FirstSubject(add: () => subjectEditor(context, l))
        else if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(
              children: [
                const Icon(Icons.auto_stories_outlined, size: 66, color: blue),
                section(l.subjects.isEmpty ? '在这里积累你的第一个小时' : '暂无匹配科目'),
                FilledButton(
                  onPressed: () => l.subjects.isEmpty
                      ? subjectEditor(context, l)
                      : setState(() {
                          search.clear();
                          filter = 0;
                        }),
                  child: Text(l.subjects.isEmpty ? '添加第一门科目' : '清空筛选'),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (c, b) {
              final n = (b.maxWidth / 164).round().clamp(1, 10);
              final width = (b.maxWidth - 14 * (n - 1)) / n;
              return Wrap(
                spacing: 14,
                runSpacing: 16,
                children: [
                  for (final s in rows) SizedBox(width: width, child: card(s)),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget pond() => Pond(
    l.preview.total + l.extra(t),
    visitor: Platform.isWindows ? l.visitor : null,
    light: l.prefs['light'] ?? 0,
    eco: l.prefs['eco'] == true,
    fish: fish,
    decorations: l.decorations,
  );
  Widget gallery() => deck
      ? Shelf(
          l,
          pondPreview: pond,
          pondPage: () => ListView(
            padding: const EdgeInsets.all(22),
            children: pondContent(),
          ),
          expedition: (sprint) => Camp(l, desktop: true, sprint: sprint),
        )
      : ListView(
          children: [
            section('游戏厅'),
            walletButton(context, l),
            ...pondContent(),
            Camp(l),
            Shelf(l),
            ...fishIndex(),
          ],
        );
  List<Widget> pondContent() => [
    if (deck)
      Safari(l, fish, l.preview.total + l.extra(t))
    else ...[
      section('窗边鱼塘'),
      SizedBox(height: 240, child: pond()),
    ],
    Shop(l, fish),
    if (deck) ...fishIndex(),
  ];
  List<Widget> fishIndex() => [
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        section('鱼塘图鉴'),
        TextButton(
          onPressed: () => l.preference('fish', null),
          child: const Text('自动展示'),
        ),
      ],
    ),
    for (final e in unlocks.entries)
      if (fishColors.containsKey(e.key) &&
          (e.key == 0 || l.owned.contains(e.value)))
        CheckboxListTile(
          value: fish.contains(e.key),
          title: Text(e.value),
          secondary: Icon(Icons.water, color: fishColors[e.key]),
          onChanged: (v) {
            final selected = fish;
            if (v == true) {
              selected.add(e.key);
            } else {
              selected.remove(e.key);
            }
            if (selected.isNotEmpty) l.preference('fish', selected);
          },
        )
      else
        ListTile(
          title: Text(e.value),
          subtitle: Text(l.owned.contains(e.value) ? '已解锁' : '累计 ${e.key} 分钟'),
        ),
  ];
  Widget companionPanel() => ExpansionTile(
    initiallyExpanded: true,
    title: DropdownButton<bool>(
      isExpanded: true,
      value: l.prefs['battle'] ?? false,
      items: const [
        DropdownMenuItem(value: false, child: Text('窗边鱼塘')),
        DropdownMenuItem(value: true, child: Text('余烬远征')),
      ],
      onChanged: (v) => l.preference('battle', v),
    ),
    trailing: IconButton(
      onPressed: () => showDialog(
        context: context,
        builder: (c) => Dialog.fullscreen(
          child: Stack(
            fit: StackFit.expand,
            children: [
              l.prefs['battle'] == true ? Battle(l.stage()) : pond(),
              Align(
                alignment: Alignment.topRight,
                child: CloseButton(onPressed: () => Navigator.pop(c)),
              ),
            ],
          ),
        ),
      ),
      icon: const Icon(Icons.fullscreen),
    ),
    children: [
      SizedBox(
        height: 184,
        child: l.prefs['battle'] == true ? Battle(l.stage()) : pond(),
      ),
    ],
  );
  Widget detail(Json s) {
    final id = s['id'], ms = total(id);
    final next = milestones.where((n) => n * hour > ms).firstOrNull;
    final history =
        l.sessions
            .where(
              (v) =>
                  v['subject'] == id &&
                  v['deleted'] != true &&
                  v['state'] == 'done',
            )
            .toList()
          ..sort((a, b) => b['start'].compareTo(a['start']));
    final controls = Row(
      mainAxisSize: deck ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (!deck)
          IconButton(
            onPressed: () => go(0),
            icon: const Icon(Icons.arrow_back),
          ),
        if (!deck) const Spacer(),
        IconButton(
          tooltip: '收藏',
          onPressed: () => attempt(
            context,
            () => l.saveSubject({...s, 'favorite': s['favorite'] != true}),
          ),
          icon: Icon(
            s['favorite'] == true ? Icons.star : Icons.star_outline,
            color: gold,
          ),
        ),
        IconButton(
          tooltip: '编辑',
          onPressed: () => subjectEditor(context, l, s),
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: '归档或恢复',
          onPressed: () => attempt(
            context,
            () => l.saveSubject({...s, 'archived': s['archived'] != true}),
          ),
          icon: Icon(
            s['archived'] == true
                ? Icons.unarchive_outlined
                : Icons.archive_outlined,
          ),
        ),
      ],
    );
    if (deck) return _profile(s, ms, next, history, controls);
    return ListView(
      key: ValueKey(id),
      children: [
        controls,
        SizedBox(
          height: 224,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Cover(s, wide: true),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xf0101720),
                      Color(0x82101720),
                      Color(0x22101720),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Text(
                      s['name'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    InkWell(
                      onTap: () => message(context, clock(ms)),
                      child: FittedBox(
                        child: Text(
                          ms == 0 ? '尚未学习' : duration(ms),
                          style: digits.copyWith(fontSize: 34, color: blue),
                        ),
                      ),
                    ),
                    if (s['archived'] != true) play(s),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (s['intro'] != '')
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(s['intro']),
          ),
        if (Platform.isWindows)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.picture_in_picture_alt),
              label: const Text('放在桌边'),
              onPressed: () => attempt(context, bridge.open),
            ),
          ),
        if (l.prefs['hide'] != true) companionPanel(),
        Wrap(
          spacing: 24,
          children: [
            metric(context, '近 14 天', recent(id)),
            Text('最后学习\n${stamp(l, l.preview.last[id])}'),
          ],
        ),
        section(next == null ? '全部达成' : '下一里程碑   $next 小时'),
        LinearProgressIndicator(
          value: next == null ? 1 : ms / (next * hour),
          color: gold,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            section('最近记录'),
            TextButton(onPressed: () => go(2, id), child: const Text('查看全部')),
          ],
        ),
        for (final v in history.take(10))
          ListTile(
            title: Text(stamp(l, v['start'])),
            subtitle: Text(clock(l.saved.sessions[v['id']] ?? 0)),
          ),
      ],
    );
  }

  Widget settings() => ListView(
    children: [
      section('设置'),
      if (Platform.isWindows)
        SwitchListTile(
          title: const Text('游戏库模式'),
          subtitle: const Text('窗口宽度达到 840 时使用横幅与紧凑科目列表'),
          value: l.prefs['desktopLibrary'] != false,
          onChanged: (v) =>
              attempt(context, () => l.preference('desktopLibrary', v)),
        ),
      if (Platform.isWindows)
        SwitchListTile(
          title: const Text('开始学习时自动进入全屏专注模式'),
          subtitle: const Text('点击或按空格跳过开场，Esc 退出全屏并保留计时'),
          value: l.prefs['autoFocus'] != false,
          onChanged: (v) =>
              attempt(context, () => l.preference('autoFocus', v)),
        ),
      Transfer(l),
      for (final pair in [('eco', '节能模式 · 15 FPS'), ('hide', '隐藏学习页鱼塘')])
        SwitchListTile(
          title: Text(pair.$2),
          value: l.prefs[pair.$1] == true,
          onChanged: (v) => l.preference(pair.$1, v),
        ),
      section('统计时区'),
      DropdownButton<String>(
        value: l.zone.name,
        isExpanded: true,
        items: [
          for (final z in [
            'Asia/Shanghai',
            'Asia/Tokyo',
            'UTC',
            'America/New_York',
            'Europe/London',
          ])
            DropdownMenuItem(value: z, child: Text(z)),
        ],
        onChanged: (v) => l.preference('zone', v),
      ),
    ],
  );
  Widget bar() {
    final id = l.active!['subject'];
    return Material(
      color: panel,
      child: Row(
        children: [
          Expanded(
            child: ListTile(
              onTap: () => go(0, id),
              title: Text(
                '${l.running ? '正在学习' : '已暂停'} · ${l.name(id)}',
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                clock(l.elapsed(t)),
                style: digits.copyWith(color: blue, fontSize: 18),
              ),
            ),
          ),
          if (Platform.isWindows)
            IconButton(
              tooltip: '进入专注模式',
              onPressed: () => enterFocus(),
              icon: const Icon(Icons.fullscreen),
            ),
          IconButton(
            tooltip: l.running ? '暂停' : '继续',
            onPressed: () =>
                l.running ? command('paused') : command('running', id),
            icon: Icon(l.running ? Icons.pause : Icons.play_arrow, color: blue),
          ),
          TextButton.icon(
            onPressed: () => command('done'),
            icon: const Icon(Icons.stop),
            label: const Text('结束'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (focusSession != null && focusSession == l.active?['id']) {
      final String subject = l.active!['subject'];
      return FocusMode(
        skin: l.equipped(Slot.focus),
        intro: showIntro,
        running: l.running,
        subject: l.name(subject),
        elapsed: l.elapsed(t),
        leave: () => setState(() => focusSession = null),
        toggle: () =>
            l.running ? command('paused') : command('running', subject),
        finish: () => command('done'),
      );
    }
    final desktop = MediaQuery.sizeOf(context).width >= 840;
    final page = switch (tab) {
      0 => selected == null ? grid(desktop) : detail(l.subject(selected!)),
      1 => gallery(),
      2 => History(l, selected),
      4 => ProfilePage(l, key: const ValueKey('profile'), onWall: () => go(5)),
      5 => ProfilePage(
        l,
        key: const ValueKey('acm'),
        startWall: true,
        onProfile: () => go(4),
      ),
      _ => settings(),
    };
    if (deck) return _desktop(page);
    return PopScope(
      canPop: tab == 0 && selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(0);
      },
      child: Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              if (desktop)
                Material(color: const Color(0xff101720), child: sidebar()),
              Expanded(
                child: Column(
                  children: [
                    if (l.suspect)
                      const Text('设备时间变化，请核对记录', style: TextStyle(color: gold)),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: desktop ? 28 : 14,
                          vertical: 8,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: KeyedSubtree(
                            key: ValueKey((tab, selected)),
                            child: page,
                          ),
                        ),
                      ),
                    ),
                    if (l.active != null) bar(),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: desktop
            ? null
            : NavigationBar(
                selectedIndex: tab,
                onDestinationSelected: go,
                destinations: [
                  for (int i = 0; i < (Platform.isWindows ? 6 : 4); i++)
                    NavigationDestination(icon: Icon(icons[i]), label: tabs[i]),
                ],
              ),
      ),
    );
  }
}
