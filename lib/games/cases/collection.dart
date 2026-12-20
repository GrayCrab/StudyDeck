part of 'shelf.dart';

extension _Collection on _ShelfState {
  Widget card(Json p, VoidCallback tap, {String? id}) {
    final rank = quality(p['type']), shade = colors[rank];
    return _Hover(
      accent: shade,
      onTap: tap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [shade.withValues(alpha: .18), _steel],
          ),
          border: Border(bottom: BorderSide(color: shade, width: 3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 92,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(painter: Relic(p)),
                  if (id != null)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Column(
                        children: [
                          if (list('locked').contains(id))
                            const Icon(Icons.lock, size: 16, color: muted),
                          if (list('fav').contains(id))
                            const Icon(Icons.star, size: 16, color: gold),
                          if (list('display').contains(id))
                            const Icon(Icons.push_pin, size: 16, color: blue),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Text(
              itemName(p),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              id == null ? rarity[rank] : wear(wearValue(p)),
              style: TextStyle(color: shade, fontSize: 12),
            ),
            if (id != null)
              Text(
                decimal(wearValue(p)),
                style: digits.copyWith(color: muted, fontSize: 12),
              ),
            const SizedBox(height: 7),
          ],
        ),
      ),
    );
  }

  List<Widget> station(int count) => [
    if (l.prefs['block'] != true) ...[
      heading('升级奖励 · ${l.drops.length} 箱待开启', '学习、ACM 与通行证升级奖励'),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          for (final gift in l.drops.take(1))
            FilledButton.icon(
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                '免费开启 · ${boxes[gift.theme(l.device)]} · ${gift.label}',
              ),
              onPressed: busy ? null : () => open(gift: gift),
            ),
        ],
      ),
      const SizedBox(height: 16),
    ],
    ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: CustomPaint(
        painter: _Orbit(box),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '星轨补给站',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (int i = 0; i < 3; i++)
                          ChoiceChip(
                            label: Text(boxes[i]),
                            selected: i == box,
                            onSelected: busy
                                ? null
                                : (_) => update(() => box = i),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (l.prefs['block'] != true)
                      FilledButton.icon(
                        onPressed: busy ? null : open,
                        icon: const Icon(Icons.inventory_2_outlined),
                        label: Text('开启${boxes[box]} · $boxPrice 时分'),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 18),
              Expanded(
                child: Center(
                  child: CustomPaint(
                    size: const Size.square(140),
                    painter: Relic({
                      'box': box,
                      'type': 11,
                      'wear': 0,
                      'pattern': 230,
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    heading(
      '主题图鉴',
      '已收集 $count / 12    ·    徽章 ${count ~/ 4} 阶    ·    点击藏品旋转预览',
    ),
    Wrap(
      spacing: 18,
      runSpacing: 8,
      children: [
        for (int i = 0; i < 5; i++)
          Text(
            '${rarity[i]} ${odds[i]}  ·  单款 ${single[i]}',
            style: TextStyle(color: colors[i], fontSize: 13),
          ),
      ],
    ),
    const SizedBox(height: 16),
    LayoutBuilder(
      builder: (c, b) {
        final cols = (b.maxWidth / 128).floor().clamp(4, 6);
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (int j = 0; j < 12; j++)
              Builder(
                builder: (_) {
                  final Json p = {
                    'box': box,
                    'type': j,
                    'pattern': j * 37,
                    'wear': 0,
                  };
                  return SizedBox(
                    width: (b.maxWidth + 10) / cols - 10.1,
                    child: card(p, () => detail(p)),
                  );
                },
              ),
          ],
        );
      },
    ),
    const SizedBox(height: 18),
    const Text(
      '每箱独立抽取，无保底。磨损服从截断正态分布，中心 0.21，标准差 0.145。纹样均匀随机。',
      style: TextStyle(color: muted, fontSize: 13),
    ),
    for (final pair in [('mute', '静音'), ('block', '隐藏开箱入口')])
      SwitchListTile(
        title: Text(pair.$2),
        value: l.prefs[pair.$1] == true,
        onChanged: (v) => l.preference(pair.$1, v),
      ),
  ];
  Widget picker(List<String> labels, int index, ValueChanged<int> onChange) =>
      DropdownButton<int>(
        value: index,
        isDense: true,
        underline: const SizedBox.shrink(),
        dropdownColor: _steel,
        items: [
          for (int i = 0; i < labels.length; i++)
            DropdownMenuItem(
              value: i,
              child: Text(labels[i], style: const TextStyle(fontSize: 14)),
            ),
        ],
        onChanged: (i) => update(() => onChange(i!)),
      );
  Widget collection(List<Json> items) {
    const sorts = ['最新获得', '最早获得', '磨损升序', '磨损降序', '品质优先'];
    items.removeWhere(
      (e) => !('${itemName(e['payload'])} ${e['id']}').toLowerCase().contains(
        query.trim().toLowerCase(),
      ),
    );
    int key(Json e) => switch (sort) {
      '磨损升序' => wearValue(e['payload']),
      '磨损降序' => -wearValue(e['payload']),
      '品质优先' => -quality(e['payload']['type']),
      '最早获得' => e['created'],
      _ => -(e['created'] as int),
    };
    items.sort((a, b) => key(a).compareTo(key(b)));
    final selected = items.where((e) => e['id'] == inspected).firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            '我的库存',
            '${items.length} 件',
            action: SizedBox(
              width: 204,
              child: TextFormField(
                initialValue: query,
                onChanged: (v) => update(() => query = v),
                decoration: const InputDecoration(
                  isDense: true,
                  prefixIcon: Icon(Icons.search),
                  hintText: '名称或编号',
                ),
              ),
            ),
          ),
          Wrap(
            spacing: 15,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              picker(['全部系列', ...boxes], group + 1, (i) => group = i - 1),
              picker(['全部品质', ...rarity], filter + 1, (i) => filter = i - 1),
              picker(
                ['全部磨损', ...conditions],
                condition == null ? 0 : conditions.indexOf(condition!) + 1,
                (i) => condition = i == 0 ? null : conditions[i - 1],
              ),
              picker(sorts, sorts.indexOf(sort), (i) => sort = sorts[i]),
              FilterChip(
                label: const Text('仅收藏'),
                selected: favorite,
                onSelected: (v) => update(() => favorite = v),
              ),
              FilterChip(
                label: const Text('展柜'),
                selected: displayOnly,
                onSelected: (v) => update(() => displayOnly = v),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Text(
                            '没有符合条件的藏品',
                            style: TextStyle(color: muted),
                          ),
                        )
                      : GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 174,
                                mainAxisExtent: 166,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                          itemCount: items.length,
                          itemBuilder: (_, i) {
                            final e = items[i];
                            return card(
                              e['payload'],
                              () => update(() => inspected = e['id']),
                              id: e['id'],
                            );
                          },
                        ),
                ),
                if (selected != null)
                  SizedBox(
                    width: 282,
                    child: Card(
                      color: _steel,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(14),
                        child: inspector(
                          selected['payload'],
                          selected['id'],
                          false,
                          () => update(() => inspected = null),
                          side: true,
                          key: ValueKey(selected['id']),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> showRelic(Json p, String? id, bool fresh) => showDialog<void>(
    context: context,
    builder: (c) => Dialog(
      backgroundColor: _ink,
      child: SizedBox(
        width: 392,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: inspector(p, id, fresh, () => Navigator.pop(c)),
        ),
      ),
    ),
  );
  Widget inspector(
    Json p,
    String? id,
    bool fresh,
    VoidCallback close, {
    bool side = false,
    Key? key,
  }) {
    double angle = 0;
    final rank = quality(p['type']), shade = colors[rank], value = wearValue(p);
    final event = l.events.where((e) => e['id'] == id).firstOrNull;
    return StatefulBuilder(
      key: key,
      builder: (c, refresh) {
        final locked = list('locked').contains(id);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${fresh ? '新获得  ·  ' : ''}${itemName(p)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: shade,
                      fontSize: 20,
                    ),
                  ),
                ),
                CloseButton(onPressed: close),
              ],
            ),
            Text(
              '${boxes[p['box']]}   /   ${rarity[rank]}    ·    纹样 ${p['pattern'].toString().padLeft(3, '0')}',
              style: const TextStyle(color: muted),
            ),
            TweenAnimationBuilder<double>(
              duration: Duration(
                milliseconds: fresh && l.prefs['eco'] != true ? 650 : 0,
              ),
              tween: Tween(begin: .4, end: 1),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                height: side ? 152 : 215,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [shade.withValues(alpha: .48), Colors.transparent],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (rank == 4) CustomPaint(painter: _Rays(shade)),
                    Transform.rotate(
                      angle: angle,
                      child: CustomPaint(painter: Relic(p)),
                    ),
                  ],
                ),
              ),
            ),
            Slider(
              value: angle,
              max: math.pi * 2,
              onChanged: (v) => refresh(() => angle = v),
            ),
            if (id != null) ...[
              Text('${wear(value)}    ${decimal(value)}', style: digits),
              const SizedBox(height: 7),
              LinearProgressIndicator(
                value: value / scale,
                color: shade,
                backgroundColor: Colors.white12,
              ),
              const SizedBox(height: 12),
              if (event != null)
                Text(
                  '${event['kind'] == 'trade' ? '汰换' : '开箱'}  ·  ${stamp(l, event['created'], dateOnly: true)}',
                  style: const TextStyle(color: muted),
                ),
              SelectableText(
                '#$id',
                style: const TextStyle(fontSize: 11, color: muted),
              ),
              Wrap(
                children: [
                  for (final pair in [
                    ('fav', '收藏'),
                    ('display', '展示'),
                    ('locked', '锁定'),
                  ])
                    TextButton(
                      onPressed: () async {
                        await toggle(id, pair.$1);
                        if (c.mounted) refresh(() {});
                      },
                      child: Text(
                        '${list(pair.$1).contains(id) ? '取消' : ''}${pair.$2}',
                      ),
                    ),
                ],
              ),
              if (rank < 4 && !fresh)
                FilledButton(
                  onPressed: locked
                      ? null
                      : () {
                          if (!side) close();
                          trade(id);
                        },
                  child: Text(locked ? '已锁定' : '加入汰换合同'),
                ),
            ] else
              const Text(
                '图鉴预览  ·  实际纹样与磨损随机',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted),
              ),
          ],
        );
      },
    );
  }
}

class _Rays extends CustomPainter {
  final Color tint;
  const _Rays(this.tint);
  @override
  bool shouldRepaint(_Rays old) => false;
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide * .48;
    canvas.translate(size.width / 2, size.height / 2);
    final p = Paint()..color = tint.withValues(alpha: .65);
    for (int i = 0; i < 48; i++) {
      canvas.rotate(math.pi / 24);
      canvas.drawLine(
        Offset(0, r * .45),
        Offset(0, r * (i.isEven ? 1 : .78)),
        p,
      );
    }
  }
}
