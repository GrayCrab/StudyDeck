import '../data/season_style.dart';
import 'season_art.dart';
import 'wardrobe.dart';
import 'dart:math';
import 'dart:io';
import 'dart:isolate';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import '../domain/oj.dart';
import 'package:material_ui/material_ui.dart';
import '../data/library.dart';
import '../data/missions.dart';
import '../domain/activity.dart';
import '../domain/time.dart';
import '../games/cases/art.dart';
import '../games/cases/catalog.dart';
import 'common.dart';
part 'submissions.dart';

const _surface = Color(0xff1d2836), _dark = Color(0xff101821);
const _greens = [
  Color(0xff24313c),
  Color(0xff105838),
  Color(0xff15814a),
  Color(0xff24b767),
  Color(0xff6ee68c),
];
String _date(DateTime d) => d.toString().substring(0, 10);

void celebrate(
  BuildContext context,
  Library l,
  int before,
  String summary,
  VoidCallback open,
) {
  final total = l.saved.total, gain = total ~/ minute - before ~/ minute;
  final up = studyLevel(total) > studyLevel(before);
  final reduced =
      l.prefs['eco'] == true || MediaQuery.disableAnimationsOf(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        showCloseIcon: true,
        content: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduced ? 0 : 1100),
          curve: Curves.easeOutCubic,
          builder: (_, t, child) {
            final now = before + ((total - before) * t).round();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Transform.scale(
                      scale: 1 + .32 * sin(t * pi),
                      child: Icon(
                        up ? Icons.emoji_events : Icons.check_circle,
                        color: up ? gold : green,
                      ),
                    ),
                    Text(
                      up
                          ? '等级提升  Lv.${studyLevel(now)}'
                          : '学习完成  Lv.${studyLevel(now)}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '+${(gain * t).round()} 时分',
                      style: digits.copyWith(color: gold),
                    ),
                    TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        open();
                      },
                      child: const Text('查看主页'),
                    ),
                  ],
                ),
                LinearProgressIndicator(
                  value: (now % levelStep) / levelStep,
                  color: green,
                  backgroundColor: _dark,
                ),
                const SizedBox(height: 9),
                child!,
              ],
            );
          },
          child: Text(summary, maxLines: 4, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
}

class ProfilePage extends StatefulWidget {
  final Library l;
  final Future<Training> Function(String) readSource;
  final bool startWall;
  final VoidCallback? onWall, onProfile;
  const ProfilePage(
    this.l, {
    super.key,
    this.readSource = readTraining,
    this.startWall = false,
    this.onWall,
    this.onProfile,
  });
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    if (widget.startWall) {
      oj = true;
      loadTraining();
    }
  }

  Training? training;
  bool oj = false, busy = false, solved = false;
  int platform = -1;
  String? error, source;
  String syncTime = '';
  void update(VoidCallback fn) => setState(fn);
  void switchWall(bool value) {
    setState(() {
      oj = value;
      day = null;
      page = 0;
      year = today.year;
      query = '';
      count = false;
      platform = -1;
      solved = false;
    });
    if (value) loadTraining();
  }

  Library get l => widget.l;
  DateTime get today => calendarKey(l.zone, l.now());
  late int year = today.year;
  DateTime? day;
  int page = 0;
  bool count = false;
  String query = '';
  Totals? last;
  String? zone;
  late List<Activity> rows;
  late Map<String, String> notes;
  String get nickname => l.prefs['profileName'] ?? '学习者';
  Future<void> edit() async {
    var name = nickname;
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('修改昵称'),
        content: TextFormField(
          initialValue: name,
          maxLength: 18,
          autofocus: true,
          onChanged: (v) => name = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, name.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (text != null && text.isNotEmpty)
      await l.preference('profileName', text);
  }

  Widget acmEntry() {
    final int? n = l.prefs['acmSolved'];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: const Color(0xff1e354a),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: widget.onWall ?? () => switchWall(true),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                const Icon(Icons.code, color: blue),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'ACM 提交墙',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: blue,
                        ),
                      ),
                      if (n != null) ...[
                        Text(
                          'Lv.${acLevel(n)}',
                          style: digits.copyWith(color: gold),
                        ),
                        Text(
                          '已通过 $n 题   ·   还差 ${nextAc(n)} 题升级',
                          style: const TextStyle(color: muted),
                        ),
                      ] else
                        const Text(
                          '查看训练等级和各平台过题记录',
                          style: TextStyle(color: muted),
                        ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: blue),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget header() {
    final frame = l.equipped(Slot.frame), background = l.equipped(Slot.profile);
    final avatar = CircleAvatar(
      radius: 29,
      backgroundColor: blue,
      child: Text(
        nickname.characters.first,
        style: const TextStyle(
          fontSize: 27,
          color: _dark,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
    final total = l.saved.total;
    final now = today;
    final week = List.filled(7, 0);
    for (final row in rows) {
      final offset = now.difference(row.date).inDays;
      if (offset >= 0 && offset < 7) week[6 - offset] += row.ms;
    }
    final high = week.fold<int>(minute, max);
    final display = inventory(
      l.events,
    ).where((e) => (l.prefs['display'] ?? []).contains(e['id'])).take(3);
    final days = rows.map((e) => e.date).toSet();
    final best = l.saved.subjects.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final content = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: background != null
            ? null
            : const LinearGradient(
                colors: [
                  Color(0xff214966),
                  Color(0xff202f49),
                  Color(0xff22263f),
                ],
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (frame == null)
                avatar
              else
                Framed(frame, avatar, eco: l.prefs['eco'] == true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            nickname,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '赛季衣橱',
                          onPressed: () => wardrobe(context, l),
                          icon: const Icon(
                            Icons.palette_outlined,
                            size: 19,
                            color: gold,
                          ),
                        ),
                        IconButton(
                          onPressed: edit,
                          tooltip: '修改昵称',
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Lv.${studyLevel(total)}    ·    距升级 ${clock(levelStep - total % levelStep + 999)}',
                      style: digits.copyWith(color: green, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 295),
                      child: LinearProgressIndicator(
                        color: green,
                        backgroundColor: _dark,
                        value: (total % levelStep) / levelStep,
                      ),
                    ),
                  ],
                ),
              ),
              if (MediaQuery.sizeOf(context).width >= 840)
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          '今日学习',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        Text(
                          clock(week.last),
                          style: digits.copyWith(color: green, fontSize: 19),
                        ),
                        Text(
                          '近 7 天  ${duration(week.reduce((a, b) => a + b))}',
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    for (int i = 0; i < 7; i++)
                      Tooltip(
                        message:
                            '${_date(now.subtract(Duration(days: 6 - i)))}   ${clock(week[i])}',
                        child: Container(
                          width: 12,
                          margin: const EdgeInsets.only(right: 5),
                          alignment: Alignment.bottomCenter,
                          height: 53,
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Container(
                            height: week[i] / high * 53,
                            decoration: BoxDecoration(
                              color: i == 6 ? green : blue,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              for (final e in display)
                if (MediaQuery.sizeOf(context).width >= 840)
                  Tooltip(
                    message: itemName(e['payload']),
                    child: CustomPaint(
                      size: const Size.square(60),
                      painter: Relic(e['payload']),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 30,
            runSpacing: 12,
            children: [
              for (final entry in [
                ('累计学习', duration(total)),
                ('活跃天数', '${days.length} 天'),
                ('累计记录', '${l.saved.sessions.length} 次'),
                ('最常学习', best.isEmpty ? '—' : l.name(best.first.key)),
              ])
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.$1,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    Text(entry.$2, style: digits.copyWith(fontSize: 18)),
                  ],
                ),
            ],
          ),
          const Divider(color: Colors.white12, height: 25),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              for (final badge in [
                ('初次启程', total > 0, '首次有效学习'),
                ('十小时', total >= 10 * hour, '累计 10 小时'),
                ('七日足迹', days.length >= 7, '累计学习 7 天'),
                ('百小时', total >= 100 * hour, '累计 100 小时'),
              ])
                Tooltip(
                  message: badge.$3,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        badge.$2 ? Icons.emoji_events : Icons.lock_outline,
                        color: badge.$2 ? gold : muted,
                        size: 17,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        badge.$1,
                        style: TextStyle(
                          color: badge.$2 ? gold : muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    if (background == null) return content;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: CustomPaint(painter: Sky(background), child: content),
    );
  }

  Widget heat(Map<DateTime, int> values) {
    final first = DateTime.utc(year), end = DateTime.utc(year + 1);
    final start = first.subtract(Duration(days: first.weekday % 7));
    final cols = (end.difference(start).inDays + 6) ~/ 7;
    final cuts = oj || count
        ? [1, 2, 4, 8]
        : [1, 30 * minute, 60 * minute, 120 * minute];
    final now = today;
    Widget cell(DateTime d, double size) {
      final v = values[d] ?? 0;
      final color = _greens[cuts.where((n) => v >= n).length];
      return Tooltip(
        message:
            '${_date(d)}   ${oj
                ? "$v ${solved ? "题" : "次"}"
                : count
                ? "$v 次"
                : clock(v)}',
        child: InkWell(
          key: ValueKey(_date(d)),
          onTap: () => setState(() {
            day = day == d ? null : d;
            page = 0;
          }),
          child: Container(
            width: size - 2,
            height: size - 2,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
              border: day == d || now == d
                  ? Border.all(
                      color: day == d ? Colors.white : blue,
                      width: 1.5,
                    )
                  : null,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: _dark,
        borderRadius: BorderRadius.circular(9),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (_, b) {
              final s = ((b.maxWidth - 38) / cols).clamp(10.0, 19.0);
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: cols * s + 38,
                  height: 7 * s + 26,
                  child: Stack(
                    children: [
                      for (int m = 1; m <= 12; m++)
                        Positioned(
                          left:
                              38 +
                              (DateTime.utc(year, m).difference(start).inDays ~/
                                      7) *
                                  s,
                          top: 0,
                          child: Text(
                            '$m月',
                            style: const TextStyle(fontSize: 11, color: muted),
                          ),
                        ),
                      for (final i in [1, 3, 5])
                        Positioned(
                          left: 0,
                          top: 22 + i * s,
                          child: Text(
                            '周${"日一二三四五六"[i]}',
                            style: const TextStyle(fontSize: 11, color: muted),
                          ),
                        ),
                      for (
                        int i = first.difference(start).inDays;
                        i < end.difference(start).inDays &&
                            i <= now.difference(start).inDays;
                        i++
                      )
                        Positioned(
                          left: 38 + i ~/ 7 * s,
                          top: 24 + i % 7 * s,
                          child: cell(start.add(Duration(days: i)), s),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                oj
                    ? (solved ? '首次 AC' : '提交量')
                    : count
                    ? '记录次数'
                    : '有效时长',
                style: const TextStyle(color: muted, fontSize: 12),
              ),
              for (int i = 0; i < 5; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 11, height: 11, color: _greens[i]),
                    const SizedBox(width: 4),
                    Text(
                      (oj || count
                          ? ['0', '1', '2', '4', '8+']
                          : ['0', '<30分', '30分', '1小时', '2小时+'])[i],
                      style: const TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (oj) return submissions();
    if (last != l.saved || zone != l.zone.name) {
      last = l.saved;
      zone = l.zone.name;
      rows = activities(l.saved, l.zone);
      notes = {for (final e in l.sessions) e['id']: e['note'] ?? ''};
    }
    final dates = <DateTime, int>{};
    final matches = <Activity>[];
    int ms = 0;
    for (final row in rows) {
      if (row.date.year != year) continue;
      if (query.isNotEmpty &&
          !('${l.name(row.subject)} ${notes[row.session] ?? ""}')
              .toLowerCase()
              .contains(query))
        continue;
      dates[row.date] = (dates[row.date] ?? 0) + (count ? 1 : row.ms);
      if (day == null || day == row.date) {
        matches.add(row);
        ms += row.ms;
      }
    }
    final years = {today.year, year, ...rows.map((e) => e.date.year)}.toList()
      ..sort((a, b) => b.compareTo(a));
    final pages = max(1, (matches.length + 19) ~/ 20);
    page = min(page, pages - 1);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        header(),
        if (Platform.isWindows) acmEntry(),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              '学习记录墙',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 21),
            ),
            DropdownButton<int>(
              value: year,
              items: [
                for (final y in years)
                  DropdownMenuItem(value: y, child: Text('$y 年')),
              ],
              onChanged: (v) => setState(() {
                year = v!;
                page = 0;
                day = null;
              }),
            ),
            for (final pair in [(false, '学习时长'), (true, '记录次数')])
              ChoiceChip(
                label: Text(pair.$2),
                selected: count == pair.$1,
                onSelected: (_) => setState(() => count = pair.$1),
              ),
            SizedBox(
              width: 218,
              child: TextField(
                onChanged: (v) => setState(() {
                  query = v.toLowerCase().trim();
                  page = 0;
                }),
                decoration: const InputDecoration(
                  hintText: '搜索科目或备注',
                  isDense: true,
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        heat(dates),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              onPressed: day == null
                  ? null
                  : () => setState(() {
                      day = null;
                      page = 0;
                    }),
              child: Text(day == null ? '全年记录' : '${_date(day!)}  ×'),
            ),
            Text('${matches.length} 条   ·   ${clock(ms)}', style: digits),
            IconButton(
              onPressed: page > 0 ? () => setState(() => page--) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${page + 1} / $pages'),
            IconButton(
              onPressed: page + 1 < pages ? () => setState(() => page++) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (matches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('没有符合条件的已结算学习记录'),
          ),
        for (final row in matches.skip(page * 20).take(20))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: row.ms >= hour ? const Color(0xff203c38) : _surface,
              border: const Border(bottom: BorderSide(color: Colors.white10)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  child: Text(
                    '${_date(row.date).substring(5)}\n${stamp(l, row.start).substring(11, 16)}',
                    style: digits.copyWith(color: muted, fontSize: 13),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.name(row.subject),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if ((notes[row.session] ?? '').isNotEmpty)
                        Text(
                          notes[row.session]!,
                          style: const TextStyle(color: muted),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Text(clock(row.ms), style: digits.copyWith(color: green)),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text(
          '按 $zone 统计已结算时长。跨日记录按天拆分，同一天的暂停片段合并显示。每累计 5 小时升一级。',
          style: const TextStyle(color: muted, fontSize: 12),
        ),
      ],
    );
  }
}
