part of 'camp.dart';

const _plate = Color(0xff1d2a39),
    _edge = Color(0xff324357),
    _dim = Color(0xff121d2b);

extension _Outpost on _CampState {
  Widget surface(List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _plate,
      border: Border.all(color: _edge),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
  Widget label(String s) =>
      Text(s, style: const TextStyle(color: muted, fontSize: 13));
  Widget outpost(Library l, Report r, int n) {
    final current = l.current;
    final active = current != null;
    final stage = l.stage();
    final show = trial != null;
    final data = show || !active
        ? {
            ...stage,
            'hero': hero,
            'map': map,
            'wave': 0,
            'elapsed': 0,
            'demo': show,
          }
        : stage;
    final int m = data['map'], h = data['hero'];
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LayoutBuilder(
            builder: (_, b) => SizedBox(
              height: (b.maxWidth * .5).clamp(228, 350),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Battle(
                    data,
                    key: ValueKey((show, current?['id'], m, h)),
                    caption: false,
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xdc101a2a),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '${lands[m]}   /   ${classes[h]}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 22, 14, 12),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xee080f1f)],
                        ),
                      ),
                      child: Text(
                        show
                            ? '首领试演   ·   ${foes[m][2]}   ·   无奖励'
                            : !active
                            ? '待命   ·   未消耗时分'
                            : '自动战斗    第 ${stage['wave']} / ${current['cost']} 波    ·    ${foes[m][tier(stage['wave'])]}    ·    剩余 ${clock(endOf(current) - l.now() + 999)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        surface([
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '勇者  Lv.${r.level}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              label('经验 ${r.xp % 100} / 100'),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: (r.xp % 100) / 100,
            color: green,
            backgroundColor: _dim,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 22,
            runSpacing: 6,
            children: [
              Text('完成 $n 波'),
              Text('铁屑 ${r.iron}'),
              Text('外观 ${r.drops.toSet().length} / 27'),
            ],
          ),
          const Divider(height: 24, color: _edge),
          Text(
            n < 30
                ? '再完成 ${30 - n} 波解锁星火法师和赤铜矿坑'
                : n < 90
                ? '再完成 ${90 - n} 波解锁风弓手'
                : n < 100
                ? '再完成 ${100 - n} 波解锁星夜浮岛'
                : '全部职业和地图已解锁',
            style: const TextStyle(color: blue),
          ),
        ]),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              '余烬远征',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            for (final (i, name) in ['自动远征', '免费冲刺', '装备图鉴', '战报'].indexed)
              TextButton(
                onPressed: () => change(() {
                  tab = i;
                  trial?.cancel();
                  trial = null;
                }),
                style: TextButton.styleFrom(
                  backgroundColor: tab == i
                      ? const Color(0xff264665)
                      : Colors.transparent,
                  foregroundColor: tab == i ? blue : muted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                child: Text(name),
              ),
          ],
        ),
        if (tab == 0) ...[
          const SizedBox(height: 10),
          const Text(
            '每 1 时分派遣 1 分钟，每分钟打完 1 波。出发后自动战斗，关闭软件也会继续。',
            style: TextStyle(color: muted, height: 1.5),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (_, b) {
              final right = planner(l, n);
              return b.maxWidth >= 600
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: left),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: (b.maxWidth * .42).clamp(306, 384),
                          child: right,
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [left, const SizedBox(height: 12), right],
                    );
            },
          ),
          if (l.pending.isNotEmpty) ...[
            section('远征队列   ·   点击正在战斗的队伍切换画面'),
            for (final e in l.pending)
              ListTile(
                leading: Icon(
                  e['id'] == current?['id']
                      ? Icons.play_circle
                      : Icons.schedule,
                  color: blue,
                ),
                title: Text(
                  '${lands[e['payload']['map']]}  ·  ${classes[e['payload']['hero']]}   ${e['cost']} 分钟',
                ),
                subtitle: Text(
                  '${e['payload']['start'] > l.now() ? '排队中' : '战斗中'}    ·    ${stamp(l, endOf(e))} 结束',
                ),
                enabled: e['payload']['start'] <= l.now(),
                onTap: () => l.preference('watch', e['id']),
              ),
          ],
          const SizedBox(height: 14),
          ExpansionTile(
            title: const Text('掉落和解锁规则'),
            children: const [
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  '每次派遣从第 1 波开始。普通波有 5% 概率获得外观，第 5、15、25 … 波为精英，概率 25%。每 10 波遇到一次首领，必掉一件外观。\n\n外观可能重复，只改变造型。经验每满 100 升一级，铁屑累计解锁染色。远征不产生新的时分。',
                  style: TextStyle(height: 1.6, color: muted),
                ),
              ),
            ],
          ),
        ] else if (tab == 1)
          Trials(l)
        else if (tab == 2) ...[
          section('装备图鉴   ${r.drops.toSet().length} / 27'),
          label('选择已获得的外观即可装备。染色只需累计铁屑，不消耗材料。'),
          Wrap(
            spacing: 8,
            children: [
              for (int i = 0; i < 4; i++)
                ChoiceChip(
                  label: Text('${dyes[i]} · ${[0, 50, 150, 300][i]} 铁屑'),
                  selected: (l.prefs['dye'] ?? 0) == i,
                  onSelected: r.iron < [0, 50, 150, 300][i]
                      ? null
                      : (_) => l.preference('dye', i),
                ),
            ],
          ),
          for (int j = 0; j < 3; j++)
            ExpansionTile(
              title: Text(lands[j]),
              initiallyExpanded: j == map,
              children: [
                for (int i = j * 9; i < (j + 1) * 9; i++)
                  ListTile(
                    leading: Icon(
                      [Icons.bolt, Icons.shield, Icons.directions_walk][i % 3],
                    ),
                    title: Text(gearName(i)),
                    trailing: Text(
                      l.prefs['gear${i % 3}'] == i
                          ? '已装备'
                          : '× ${r.drops.where((g) => g == i).length}',
                    ),
                    enabled: r.drops.contains(i),
                    selected: l.prefs['gear${i % 3}'] == i,
                    onTap: () => l.preference('gear${i % 3}', i),
                  ),
              ],
            ),
        ] else ...[
          section('远征战报   ·   ${r.xp} 经验'),
          if (l.orders.isEmpty) label('还没有派遣过勇者，完成第一波后可在这里查看奖励。'),
          for (final e in l.orders.toList().reversed)
            report(
              Report(l.waves.where((w) => w['order'] == e['id'])),
              l,
              e['created'],
            ),
        ],
      ],
    );
  }

  Widget planner(Library l, int n) {
    final plan = ExpeditionPlan(minutes),
        need = l.wallet.need(minutes),
        queue = l.pending.any((e) => e['device'] == l.device);
    Widget select(bool role) {
      final names = role ? classes : lands, levels = role ? heroAt : landAt;
      return Expanded(
        child: DropdownButtonFormField<int>(
          initialValue: role ? hero : map,
          isExpanded: true,
          dropdownColor: _plate,
          decoration: InputDecoration(
            labelText: role ? '职业' : '地图',
            contentPadding: const EdgeInsets.fromLTRB(10, 12, 6, 12),
          ),
          items: [
            for (int i = 0; i < 3; i++)
              DropdownMenuItem(
                value: i,
                enabled: n >= levels[i],
                child: Text(
                  n >= levels[i] ? names[i] : '${names[i]} ${levels[i]}波',
                  style: TextStyle(
                    color: n >= levels[i] ? Colors.white : muted,
                    fontSize: 13,
                  ),
                ),
              ),
          ],
          onChanged: buying
              ? null
              : (v) => change(() {
                  if (role) {
                    hero = v!;
                  } else {
                    map = v!;
                  }
                  trial?.cancel();
                  trial = null;
                }),
        ),
      );
    }

    return surface([
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            '派遣队伍',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            '余额 ${l.wallet.balance} 时分',
            style: const TextStyle(color: gold),
          ),
        ],
      ),
      const SizedBox(height: 19),
      Row(children: [select(true), const SizedBox(width: 10), select(false)]),
      const SizedBox(height: 13),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          label('派遣时长'),
          TextButton(
            onPressed: buying ? null : customTime,
            child: Text('自定义  $minutes 分钟 ›'),
          ),
        ],
      ),
      Row(
        children: [
          for (int i in [5, 10, 15, 30, 60])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: TextButton(
                  onPressed: buying ? null : () => change(() => minutes = i),
                  style: TextButton.styleFrom(
                    backgroundColor: minutes == i
                        ? const Color(0xff295a76)
                        : _dim,
                    foregroundColor: minutes == i ? Colors.white : muted,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text('$i 分', style: const TextStyle(fontSize: 13)),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 13),
      Container(
        decoration: BoxDecoration(
          color: _dim,
          borderRadius: BorderRadius.circular(7),
        ),
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$minutes 波   ·   普通 ${plan.ordinary}   精英 ${plan.elites}   首领 ${plan.bosses}',
            ),
            const SizedBox(height: 8),
            Text(
              '经验 +${plan.xp}      铁屑 +${plan.iron}',
              style: const TextStyle(color: green, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              plan.bosses == 0
                  ? '派遣满 10 分钟可挑战首领，必掉外观'
                  : '${foes[map][2]} × ${plan.bosses}    ·    至少 ${plan.bosses} 件外观',
              style: const TextStyle(color: gold, fontSize: 13),
            ),
          ],
        ),
      ),
      const SizedBox(height: 13),
      if (need > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: label('还需有效学习 ${clock(need + 999)}'),
        ),
      FilledButton.icon(
        onPressed: buying || need > 0 ? null : launch,
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text('${queue ? "加入队列" : "出发"}  ·  $minutes 时分'),
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xff48d1aa),
          foregroundColor: _dim,
          minimumSize: const Size(0, 47),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      TextButton(
        onPressed: buying
            ? null
            : () => change(() {
                final stop = trial != null;
                trial?.cancel();
                trial = stop
                    ? null
                    : Timer(
                        const Duration(seconds: 10),
                        () => change(() => trial = null),
                      );
              }),
        child: Text(trial != null ? '结束试演' : '免费试演 10 秒'),
      ),
    ]);
  }

  Future<void> launch() async {
    if (buying) return;
    change(() => buying = true);
    try {
      final e = await checkout(context, widget.l, Kind.expedition, {
        'hero': hero,
        'map': map,
        'minutes': minutes,
      });
      if (mounted && e != null) {
        trial?.cancel();
        trial = null;
        message(
          context,
          '${lands[map]} · ${classes[hero]}已派遣，${stamp(widget.l, endOf(e))} 结束',
        );
      }
    } finally {
      if (mounted) change(() => buying = false);
    }
  }

  Future<void> customTime() async {
    int value = minutes;
    final chosen = await showDialog<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) => AlertDialog(
          title: Text('派遣 $value 分钟'),
          content: SizedBox(
            width: 390,
            child: Row(
              children: [
                IconButton(
                  onPressed: value > 1 ? () => refresh(() => value--) : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Slider(
                    min: 1,
                    max: 240,
                    divisions: 239,
                    value: value.toDouble(),
                    onChanged: (v) => refresh(() => value = v.round()),
                  ),
                ),
                IconButton(
                  onPressed: value < 240 ? () => refresh(() => value++) : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, value),
              child: const Text('选用时长'),
            ),
          ],
        ),
      ),
    );
    if (mounted && chosen != null) change(() => minutes = chosen);
  }
}
