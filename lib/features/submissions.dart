part of 'profile.dart';

Future<Training> readTraining(String path) => Isolate.run(() {
  final file = File(path);
  if (file.lengthSync() > 100 * 1024 * 1024)
    throw const FormatException('文件过大');
  return Training.parse(file.readAsStringSync());
});

extension _Submissions on _ProfilePageState {
  void bindingGuide() {
    final handles = training?.handles;
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('OJ 账号绑定'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '1. 打开 PigPigMe → 设置与工具 → OJ 绑定。\n2. 填写平台账号，点击「保存并同步」。QOJ 可按提示登录授权。\n3. 回到这里同步本地记录。首次使用可选择 user-data/training.json。',
              ),
              const Divider(height: 32),
              const Text('训练文件中的账号', style: TextStyle(color: muted)),
              if (handles == null)
                const Text('尚未读取训练文件')
              else
                for (final (i, handle) in handles.indexed)
                  Text('${platforms[i]}    ${handle.isEmpty ? "未填写" : handle}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('关闭'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              loadTraining();
            },
            child: const Text('同步本地记录'),
          ),
        ],
      ),
    );
  }

  Future<void> loadTraining({bool choose = false}) async {
    if (busy) return;
    update(() {
      busy = true;
      error = null;
    });
    try {
      String? path = l.prefs['ojSource'];
      if (choose) {
        final pick = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json'],
        );
        if (pick == null) return;
        path = pick.files.single.path;
      }
      if (path == null) {
        final config = File(
          '${File(Platform.resolvedExecutable).parent.path}/StudyDeck.training',
        );
        if (await config.exists()) path = (await config.readAsString()).trim();
      }
      if (path == null || path.isEmpty) throw const FileSystemException();
      final data = await widget.readSource(path);
      if (!mounted) return;
      if (choose) await l.preference('ojSource', path);
      final oldLevel = l.highest('acm');
      await l.syncMissions(data);
      if (!mounted || !oj) return;
      if (l.highest('acm') > oldLevel)
        message(
          context,
          'ACM 升级箱 +${l.highest("acm") - oldLevel} · 前往游戏厅 → 星轨补给站开启',
        );
      update(() {
        training = data;
        source = path;
        page = 0;
        day = null;
        syncTime = stamp(l, l.now());
        if (data.attempts.isNotEmpty)
          year = calendarKey(l.zone, data.attempts.first.ms!).year;
      });
    } catch (e) {
      if (mounted)
        update(
          () => error =
              '${e is FileSystemException ? "无法读取数据源" : "请检查训练文件格式"}，请选择 PigPigMe 的 user-data/training.json。${training == null ? "" : "当前仍显示上次成功读取的数据。"}',
        );
    } finally {
      if (mounted) update(() => busy = false);
    }
  }

  Widget overview(Training data, int current) {
    final total = data.solved.length, level = acLevel(total);
    final colors = [
      blue,
      const Color(0xffb2a4ff),
      green,
      gold,
      const Color(0xff72daf7),
    ];
    final counts = [
      for (int i = 0; i < platforms.length; i++)
        data.solved.where((e) => e.platform == i).length,
    ];
    Widget metric(
      String title,
      String value,
      Color tint,
      bool active,
      VoidCallback tap,
    ) => Material(
      color: active ? const Color(0xff25465d) : const Color(0x44111d30),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? tint : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Text(value, style: digits.copyWith(color: tint, fontSize: 25)),
            ],
          ),
        ),
      ),
    );
    final badge = Row(
      children: [
        SizedBox.square(
          dimension: 76,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  duration: Duration(
                    milliseconds: l.prefs['eco'] == true ? 0 : 650,
                  ),
                  tween: Tween(begin: 0, end: total % acPerLevel / acPerLevel),
                  builder: (_, v, child) => CircularProgressIndicator(
                    value: v,
                    color: blue,
                    strokeWidth: 5,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'LV',
                    style: TextStyle(
                      color: blue,
                      letterSpacing: 2,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    '$level',
                    style: digits.copyWith(fontSize: 24, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ACM 训练等级',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '再过 ${nextAc(total)} 题升至 Lv.${level + 1}',
                style: const TextStyle(color: blue),
              ),
              const SizedBox(height: 4),
              const Text(
                '每 50 道不同题目升一级',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
    final metrics = Row(
      children: [
        for (final (i, title, value, color) in [
          (0, '全部提交', data.attempts.length, blue),
          (1, '总 AC', total, green),
          (2, '今日首次 AC', current, gold),
        ])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: metric(
                title,
                '$value',
                color,
                i == 2
                    ? day == today && solved
                    : day == null && (i == 1) == solved,
                () => update(() {
                  solved = i != 0;
                  platform = -1;
                  query = '';
                  page = 0;
                  day = i == 2 ? today : null;
                  if (i == 2) year = today.year;
                }),
              ),
            ),
          ),
      ],
    );
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xff214663), Color(0xff1b3147), Color(0xff202843)],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: LayoutBuilder(
            builder: (_, b) => b.maxWidth >= 720
                ? Row(
                    children: [
                      Expanded(flex: 4, child: badge),
                      Expanded(flex: 6, child: metrics),
                    ],
                  )
                : Column(
                    children: [badge, const SizedBox(height: 15), metrics],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (_, b) {
            final columns = b.maxWidth >= 630 ? 5 : 2;
            return Wrap(
              spacing: 9,
              runSpacing: 8,
              children: [
                for (int i = 0; i < 5; i++)
                  SizedBox(
                    width: (b.maxWidth + 9) / columns - 9.1,
                    child: Tooltip(
                      message:
                          '${data.handles[i].isEmpty ? "未绑定" : data.handles[i]}  ·  点击筛选',
                      child: Material(
                        color: platform == i
                            ? const Color(0xff2d465e)
                            : _surface,
                        borderRadius: BorderRadius.circular(7),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(7),
                          onTap: () => update(() {
                            platform = platform == i ? -1 : i;
                            day = null;
                            page = 0;
                          }),
                          child: Padding(
                            padding: const EdgeInsets.all(11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        platforms[i],
                                        style: TextStyle(
                                          color: colors[i],
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (platform == i)
                                      Icon(
                                        Icons.check,
                                        size: 15,
                                        color: colors[i],
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${counts[i]} 题',
                                  style: digits.copyWith(fontSize: 17),
                                ),
                                const SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: counts[i] / max(1, total),
                                  color: colors[i],
                                  backgroundColor: _dark,
                                  minHeight: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget submissions() {
    final data = training;
    final now = today;
    final dates = <DateTime, int>{}, years = {year, now.year};
    final filtered = <Submission>[];
    final first = data?.solved ?? <Submission>[];
    final current = first
        .where((e) => e.ms != null && calendarKey(l.zone, e.ms!) == now)
        .length;
    final from = solved ? first : data?.attempts ?? <Submission>[];
    for (final e in from) {
      final date = e.ms == null ? null : calendarKey(l.zone, e.ms!);
      if (date != null) years.add(date.year);
      if ((platform >= 0 && platform != e.platform) || !e.matches(query))
        continue;
      if (date != null && date.year == year)
        dates[date] = (dates[date] ?? 0) + 1;
      if (day == null || date == day) filtered.add(e);
    }
    const per = 100;
    final pages = max(1, (filtered.length + per - 1) ~/ per);
    final index = min(page, pages - 1);
    void reset() {
      day = null;
      page = 0;
    }

    return ListView(
      key: ValueKey((index, solved)),
      padding: const EdgeInsets.all(22),
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              tooltip: '返回个人主页',
              onPressed: widget.onProfile ?? () => switchWall(false),
              icon: const Icon(Icons.arrow_back),
            ),
            const Text(
              'ACM 提交墙',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 23),
            ),
            FilledButton.icon(
              onPressed: busy ? null : () => loadTraining(),
              icon: const Icon(Icons.refresh),
              label: const Text('同步本地记录'),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : bindingGuide,
              icon: const Icon(Icons.link),
              label: const Text('OJ 绑定'),
            ),
            TextButton(
              onPressed: busy ? null : () => loadTraining(choose: true),
              child: const Text('选择训练文件'),
            ),
            if (source != null)
              Tooltip(
                message: source!,
                child: Text(
                  '读取于 $syncTime',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          '在 PigPigMe 同步各平台后，点击这里的同步按钮重新读取。只读本地记录，无需密码。',
          style: TextStyle(color: muted),
        ),
        if (busy) const LinearProgressIndicator(),
        if (error != null) Text(error!, style: const TextStyle(color: gold)),
        if (data != null) ...[
          const SizedBox(height: 14),
          overview(data, current),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                child: TextFormField(
                  key: ValueKey((solved, day == now, platform)),
                  initialValue: query,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: '题号、标题、平台或判定',
                    isDense: true,
                  ),
                  onChanged: (v) => update(() {
                    query = v.trim().toLowerCase();
                    page = 0;
                  }),
                ),
              ),
              DropdownButton<int>(
                value: year,
                items: [
                  for (final y
                      in years.toList()..sort((a, b) => b.compareTo(a)))
                    DropdownMenuItem(value: y, child: Text('热力图  $y 年')),
                ],
                onChanged: (v) => update(() {
                  year = v!;
                  reset();
                }),
              ),
              TextButton(
                onPressed: day == null ? null : () => update(reset),
                child: Text(day == null ? '全部日期' : '${_date(day!)}  ×'),
              ),
              Text(
                '${filtered.length} 条    ${index + 1} / $pages 页',
                style: digits,
              ),
              IconButton(
                onPressed: index > 0
                    ? () => update(() => page = index - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: index + 1 < pages
                    ? () => update(() => page = index + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 10),
          heat(dates),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              '按平台和题号去重，同题多次通过只计一次。洛谷无时间的过题仅计入总 AC。日期按 ${l.zone.name} 统计。',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ),
          if (filtered.isEmpty) const Text('没有符合条件的记录'),
          for (final row in filtered.skip(index * per).take(per)) record(row),
        ],
      ],
    );
  }

  Widget record(Submission e) {
    final ac = e.result == 'AC';
    final stampText = e.ms == null
        ? '日期未知'
        : stamp(l, e.ms!).substring(0, 16).replaceFirst(' ', '\n');
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        border: Border(
          left: BorderSide(
            width: 3,
            color: ac ? green : const Color(0xffb56062),
          ),
          bottom: const BorderSide(color: Colors.white10),
        ),
      ),
      padding: const EdgeInsets.all(11),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              stampText,
              style: digits.copyWith(color: muted, fontSize: 12),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.title,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${platforms[e.platform]}  ·  ${e.key}',
                  style: const TextStyle(color: muted, fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: ac ? const Color(0xff184437) : const Color(0xff4a2a35),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              e.result,
              style: TextStyle(color: ac ? green : const Color(0xffffab9e)),
            ),
          ),
          if (e.url.isNotEmpty)
            IconButton(
              tooltip: '复制题目链接',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: e.url));
                message(context, '已复制题目链接');
              },
              icon: const Icon(Icons.link, color: muted),
            ),
        ],
      ),
    );
  }
}
