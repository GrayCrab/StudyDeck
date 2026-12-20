import '../../data/store.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../../features/common.dart';
import '../journey.dart';
import 'pond.dart';
import 'visitors.dart';

String starsLabel(int n) => '★' * n + '☆' * (3 - n);

class Safari extends StatefulWidget {
  final Library l;
  final List<int> fish;
  final int ms;
  const Safari(this.l, this.fish, this.ms, {super.key});
  @override
  State<Safari> createState() => _SafariState();
}

class _SafariState extends State<Safari> {
  bool camera = false;
  String? result;
  Library get l => widget.l;
  void shoot(int rating) {
    final id = l.visitor;
    setState(
      () => result = rating == 0
          ? '没有拍到，再试一次'
          : '${visitors[id]}    ${starsLabel(rating)}    ${rating > l.stars(id) ? "个人新纪录" : "拍摄成功"}',
    );
    if (rating > l.stars(id))
      attempt(context, () => l.personalBest('photo$id', rating));
  }

  @override
  Widget build(BuildContext context) {
    final id = l.visitor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              '窗边鱼塘',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 23),
            ),
            const Spacer(),
            DropdownButton<int>(
              value: l.prefs['light'] ?? 0,
              items: [
                for (int i = 0; i < 4; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(['跟随布置', '晴空', '日落', '星夜'][i]),
                  ),
              ],
              onChanged: (i) => l.preference('light', i),
            ),
            const SizedBox(width: 14),
            FilledButton.icon(
              onPressed: () => setState(() {
                camera = !camera;
                result = null;
              }),
              icon: Icon(
                camera ? Icons.water_drop_outlined : Icons.camera_alt_outlined,
              ),
              label: Text(camera ? '返回投喂' : '开启抓拍'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: MouseRegion(
            cursor: camera
                ? SystemMouseCursors.precise
                : SystemMouseCursors.click,
            child: SizedBox(
              height: (MediaQuery.sizeOf(context).height * .42).clamp(245, 430),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Pond(
                    widget.ms,
                    fish: widget.fish,
                    decorations: l.decorations,
                    eco: l.prefs['eco'] == true,
                    visitor: id,
                    photo: camera ? shoot : null,
                    light: l.prefs['light'] ?? 0,
                  ),
                  Positioned(
                    left: 16,
                    top: 14,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xb80e2039),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          result ??
                              '${visitors[id]}    ${starsLabel(l.stars(id))}',
                          style: TextStyle(
                            color: result == null ? Colors.white : gold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          camera ? '点击移动的取景框，越靠近中心星级越高。每位访客保留最高星级。' : '点击水面投喂小鱼，或选择一位访客开启抓拍。',
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 18),
        Text(
          '访客相册     ${l.photos} / 8     ·     ${visitIds.fold<int>(0, (a, i) => a + l.stars(i))} / 24 ★',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (c, b) {
            final width = (b.maxWidth + 8) / (b.maxWidth >= 1000 ? 8 : 4) - 8.1;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in visitIds)
                  SizedBox(
                    width: width,
                    child: Material(
                      color: id == i ? const Color(0xff244762) : panel,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                        side: BorderSide(
                          color: id == i ? blue : Colors.white10,
                        ),
                      ),
                      child: InkWell(
                        onTap: () async {
                          if (!l.reached(i)) {
                            await l.preference('targetVisit', i);
                            if (context.mounted)
                              message(
                                context,
                                '已追踪 ${prize(i)} · ${distance(i, l.saved.total)}',
                              );
                            return;
                          }
                          setState(() => result = null);
                          await l.preference('visitor', i);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Column(
                            children: [
                              Opacity(
                                opacity: l.reached(i) ? 1 : .35,
                                child: CustomPaint(
                                  size: const Size.square(66),
                                  painter: VisitorArt(i),
                                ),
                              ),
                              Text(
                                visitors[i],
                                style: TextStyle(
                                  color: l.reached(i) ? Colors.white : muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l.reached(i)
                                    ? starsLabel(l.stars(i))
                                    : '${l.targetVisit == i ? "追踪中" : "追踪"} · ${gates[i]} 分',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: l.reached(i) ? gold : blue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}
