import 'dart:math';

import 'package:timezone/timezone.dart' as tz;
import 'package:material_ui/material_ui.dart';

import '../data/library.dart';
import '../domain/time.dart';
import '../domain/session.dart';
import 'common.dart';
import '../domain/wallet.dart';

class History extends StatefulWidget {
  final Library l;
  final String? id;
  const History(this.l, this.id, {super.key});
  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> {
  Library get l => widget.l;
  late String? id = widget.id;
  String? device;
  int? date;
  Future<void> save(Json row, BuildContext c) async {
    final deleted = row['deleted'] == true;
    try {
      if (!deleted) validateParts(row['parts'], l.now());
      final after = sweep(
        fragments([
          ...l.sessions.where((s) => s['id'] != row['id']),
          {...row, 'state': 'done'},
        ], l.now()),
        corrections(l.rules),
      );
      final w = Wallet(after.total, l.events);
      if (!await confirm(
        c,
        deleted ? '删除这条学习记录？' : '确认保存？',
        '有效总时长  ${clock(l.saved.total)} → ${clock(after.total)}\n科目贡献  ${clock(l.saved.subjects[row['subject']] ?? 0)} → ${clock(after.subjects[row['subject']] ?? 0)}\n调整后余额 ${w.balance} · 待抵扣 ${w.debt}',
      ))
        return;
      await l.edit(row);
      if (c.mounted && !deleted) Navigator.pop(c);
    } catch (e) {
      if (c.mounted) message(c, e);
    }
  }

  Future<void> edit([Json? s]) async {
    if (l.active != null) {
      message(context, '请先结束当前学习');
      return;
    }
    if (l.subjects.isEmpty) {
      message(context, '请先添加科目');
      return;
    }
    final now = l.now();
    Json segment() => {'id': uid(), 'start': now - 30 * minute, 'end': now};
    final parts = s == null
        ? [segment()]
        : [for (final p in s['parts']) Json.from(p)];
    String subject = s?['subject'] ?? id ?? l.subjects.first['id'];
    String note = s?['note'] ?? '';
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          insetPadding: const EdgeInsets.all(12),
          title: Text(s == null ? '补录学习' : '编辑完整会话'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButton<String>(
                    isExpanded: true,
                    value: subject,
                    items: [
                      for (final v in l.subjects)
                        DropdownMenuItem<String>(
                          value: v['id'],
                          child: Text(
                            v['name'],
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => set(() => subject = v!),
                  ),
                  for (final p in parts)
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              for (final k in ['start', 'end'])
                                TextButton(
                                  onPressed: () async {
                                    final t = await pickTime(c, l, p[k]);
                                    if (t != null && c.mounted)
                                      set(() => p[k] = t);
                                  },
                                  child: Text(
                                    '${k == 'start' ? '从' : '至'} ${stamp(l, p[k])}',
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: parts.length == 1
                              ? null
                              : () => set(() => parts.remove(p)),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                  TextButton(
                    onPressed: () => set(() => parts.add(segment())),
                    child: const Text('添加有效片段'),
                  ),
                  TextFormField(
                    initialValue: note,
                    decoration: const InputDecoration(labelText: '备注'),
                    onChanged: (v) => note = v,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => save({
                'id': uid(),
                ...?s,
                'subject': subject,
                'parts': parts,
                'note': note,
              }, c),
              child: const Text('预览变化'),
            ),
          ],
        ),
      ),
    );
  }

  Widget overlaps() => ExpansionTile(
    title: Text('查看重叠 · ${l.saved.conflicts.length} 段'),
    children: [
      for (final v in l.saved.conflicts)
        ListTile(
          title: Text('${stamp(l, v.start)} – ${stamp(l, v.end)}'),
          subtitle: Text(
            '归属 ${l.name(v.winner.subject)}\n${v.choices.map((p) => "${l.name(p.subject)} · ${l.sessions.firstWhere((s) => s["id"] == p.session)["device"]}").join("\n")}',
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (subject) => attempt(
              context,
              () => l.assign({
                'subject': subject,
                'start': v.start,
                'end': v.end,
              }),
            ),
            itemBuilder: (_) => [
              for (final s in v.choices.map((p) => p.subject).toSet())
                PopupMenuItem(value: s, child: Text(l.name(s))),
            ],
          ),
        ),
      for (final r in l.rules.where((r) => r['deleted'] != true))
        ListTile(
          title: Text(
            '${l.saved.invalid.contains(r['id']) ? '需复核 · ' : ''}${l.name(r['subject'])} · ${stamp(l, r['start'])}',
          ),
          trailing: TextButton(
            onPressed: () =>
                attempt(context, () => l.assign({...r, 'deleted': true})),
            child: const Text('撤销'),
          ),
        ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final lines = <({int start, int end, Json row, int raw, int net})>[];
    for (final s in l.sessions) {
      if (s['state'] != 'done' ||
          s['deleted'] == true ||
          s['parts'].isEmpty ||
          id != null && id != s['subject'] ||
          device != null && device != s['device'])
        continue;
      final spans = fragments([s], l.now()).toList();
      for (int a = spans.first.start; a < spans.last.end;) {
        final b = min(midnight(l.zone, a, 1), spans.last.end);
        final raw = spans.fold<int>(0, (sum, p) => sum + p.inside(a, b));
        if (raw > 0 && (date == null || date == midnight(l.zone, a)))
          lines.add((
            start: a,
            end: b,
            row: s,
            raw: raw,
            net: l.saved.parts
                .where((p) => p.session == s['id'])
                .fold<int>(0, (sum, p) => sum + p.inside(a, b)),
          ));
        a = b;
      }
    }
    lines.sort((a, b) => b.start.compareTo(a.start));
    return ListView(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            section('学习记录'),
            FilledButton.icon(
              onPressed: () => edit(),
              icon: const Icon(Icons.add),
              label: const Text('补录'),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            PopupMenuButton<String>(
              onSelected: (v) => setState(() => id = v == '' ? null : v),
              itemBuilder: (_) => [
                const PopupMenuItem(value: '', child: Text('全部科目')),
                for (final s in l.subjects)
                  PopupMenuItem(value: s['id'], child: Text(s['name'])),
              ],
              child: Chip(label: Text(id == null ? '全部科目' : l.name(id!))),
            ),
            PopupMenuButton<String>(
              onSelected: (v) => setState(() => device = v == '' ? null : v),
              itemBuilder: (_) => [
                const PopupMenuItem(value: '', child: Text('全部设备')),
                for (final d
                    in l.sessions.map((s) => s['device'] as String).toSet())
                  PopupMenuItem(value: d, child: Text(d)),
              ],
              child: Chip(
                label: Text(device == null ? '全部设备' : device!.substring(0, 8)),
              ),
            ),
            ActionChip(
              label: Text(
                date == null ? '选择日期' : stamp(l, date, dateOnly: true),
              ),
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2200),
                );
                if (d != null && mounted)
                  setState(
                    () => date = tz.TZDateTime(
                      l.zone,
                      d.year,
                      d.month,
                      d.day,
                    ).millisecondsSinceEpoch,
                  );
              },
            ),
            if (date != null)
              IconButton(
                onPressed: () => setState(() => date = null),
                icon: const Icon(Icons.clear),
              ),
          ],
        ),
        overlaps(),
        if (lines.isEmpty) section('暂无学习记录'),
        for (final line in lines)
          Card(
            child: ListTile(
              onTap: () => edit(line.row),
              title: Text(
                '${l.name(line.row['subject'])} · ${stamp(l, line.start, dateOnly: true)}',
              ),
              subtitle: Text(
                '${stamp(l, line.start).substring(11)} — ${stamp(l, line.end).substring(11)}   暂停 ${clock(line.end - line.start - line.raw)}\n原始 ${clock(line.raw)}   有效 ${clock(line.net)}\n${line.row['source'] == 'manual' ? '补录' : '计时'} · ${line.row['device'].substring(0, 8)}  ${line.row['note']}${line.row['suspect'] == true ? ' · 时间待核对' : ''}',
              ),
              trailing: IconButton(
                tooltip: '删除',
                onPressed: () => save({...line.row, 'deleted': true}, context),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          ),
      ],
    );
  }
}
