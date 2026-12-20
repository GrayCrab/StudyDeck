import 'package:material_ui/material_ui.dart';
import '../data/library.dart';
import '../data/season_style.dart';
import '../domain/missions.dart';
import 'common.dart';
import 'season_art.dart';

Future<void> wardrobe(BuildContext context, Library l, {int tier = 1}) async {
  String season = l.currentSeason;
  bool busy = false;
  await showDialog<void>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, update) {
        final item = SeasonStyle(season, tier);
        final worn = l.equipped(item.slot)?.id == item.id;
        final owned = item.owned(l);
        final name = (l.prefs['profileName'] ?? '学习者') as String;
        return Dialog(
          backgroundColor: const Color(0xff101a27),
          insetPadding: const EdgeInsets.all(18),
          child: SizedBox(
            width: 680,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '赛季衣橱',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      DropdownButton<String>(
                        value: season,
                        items: [
                          for (final s in l.wardrobeSeasons)
                            DropdownMenuItem(value: s, child: Text(s)),
                        ],
                        onChanged: busy
                            ? null
                            : (s) => update(() => season = s!),
                      ),
                      const SizedBox(width: 14),
                      const CloseButton(),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      height: 164,
                      color: item.shadow,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (item.slot == Slot.profile ||
                              item.slot == Slot.focus)
                            CustomPaint(painter: Sky(item)),
                          if (item.slot == Slot.library)
                            Column(
                              children: [
                                Container(
                                  color: Color.lerp(
                                    item.shadow,
                                    Colors.black,
                                    .38,
                                  ),
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.layers_rounded,
                                        color: item.tint,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'StudyDeck    学习库',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: item.tint,
                                        ),
                                      ),
                                      const Text('    ACM    个人主页'),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Center(
                                    child: IgnorePointer(
                                      child: FilledButton.icon(
                                        onPressed: () {},
                                        style: FilledButton.styleFrom(
                                          backgroundColor: item.tint,
                                          foregroundColor: Colors.black,
                                        ),
                                        icon: const Icon(Icons.play_arrow),
                                        label: const Text('开始学习'),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            Center(
                              child: switch (item.slot) {
                                Slot.frame => Framed(
                                  item,
                                  CircleAvatar(
                                    radius: 35,
                                    backgroundColor: blue,
                                    child: Text(
                                      name.characters.first,
                                      style: const TextStyle(
                                        fontSize: 28,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                  eco: l.prefs['eco'] == true,
                                ),
                                Slot.focus => Text(
                                  '00:25:00',
                                  style: digits.copyWith(
                                    color: item.tint,
                                    fontSize: 44,
                                  ),
                                ),
                                _ => Text(
                                  name,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.name}  ·  ${item.slot.label}',
                              style: TextStyle(
                                color: item.tint,
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            Text(
                              owned
                                  ? '$season 限定   ·   永久拥有'
                                  : season == l.currentSeason
                                  ? '第 $tier 阶解锁   ·   ${tier * passStep} 经验'
                                  : '赛季已结束',
                              style: const TextStyle(color: muted),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: !owned || busy
                            ? null
                            : () async {
                                update(() => busy = true);
                                await attempt(
                                  c,
                                  () => l.equip(item, reset: worn),
                                );
                                if (c.mounted) update(() => busy = false);
                              },
                        child: Text(
                          !owned
                              ? '未解锁'
                              : worn
                              ? '恢复默认'
                              : '装备',
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 30),
                  LayoutBuilder(
                    builder: (c, b) {
                      final count = b.maxWidth >= 500 ? 5 : 3;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (int i = 1; i <= passLimit; i++)
                            Builder(
                              builder: (c) {
                                final option = SeasonStyle(season, i);
                                final active =
                                    l.equipped(option.slot)?.id == option.id;
                                return Material(
                                  color: i == tier ? option.shadow : panel,
                                  borderRadius: BorderRadius.circular(6),
                                  child: InkWell(
                                    onTap: busy
                                        ? null
                                        : () => update(() => tier = i),
                                    child: Container(
                                      width:
                                          (b.maxWidth - (count - 1) * 8) /
                                          count,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: i == tier
                                              ? option.tint
                                              : Colors.white10,
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          Icon(option.icon, color: option.tint),
                                          const SizedBox(height: 5),
                                          Text(option.name),
                                          Text(
                                            '$i 阶 · ${active
                                                ? "使用中"
                                                : option.owned(l)
                                                ? "已拥有"
                                                : "锁定"}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: active ? green : muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '每阶额外赠送 1 个随机箱。每类外观可独立装备，节能模式下头像框静止。',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
