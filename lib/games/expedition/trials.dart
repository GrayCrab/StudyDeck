import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../../data/library.dart';
import '../../features/common.dart';
import '../journey.dart';
import 'sprint.dart';
import 'battle.dart';

const _tints = [Color(0xff55efd2), Color(0xffffaf57), Color(0xffbd9cff)];

class Trials extends StatelessWidget {
  final Library l;
  const Trials(this.l, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 18),
      const Text(
        '余烬冲刺    /    30 秒挑战',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 6),
      Text(
        '免费挑战，不影响远征队列   ·   ${refreshHint(l.saved.total)}',
        style: TextStyle(color: muted, fontSize: 13),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          for (int i = 0; i < 3; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == 2 ? 0 : 10),
                child: Material(
                  color: panel,
                  clipBehavior: Clip.antiAlias,
                  borderRadius: BorderRadius.circular(7),
                  child: InkWell(
                    onTap: () async {
                      if (!l.reached(routes[i])) {
                        await l.preference('targetVisit', routes[i]);
                        if (context.mounted)
                          message(
                            context,
                            '已追踪 ${courses[i]} · ${distance(routes[i], l.saved.total)}',
                          );
                        return;
                      }
                      await showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => RunDialog(l, i),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 94,
                          child: CustomPaint(painter: Track(i)),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                courses[i],
                                style: TextStyle(
                                  color: _tints[i],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l.reached(routes[i])
                                    ? '${["轻松", "进阶", "极速"][i]}   ·   最高 ${l.prefs["run$i"] ?? 0} 分'
                                    : '累计学习 ${gates[routes[i]]} 分钟',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                l.reached(routes[i])
                                    ? '开始挑战  →'
                                    : l.targetVisit == routes[i]
                                    ? '已追踪'
                                    : '追踪目标',
                                style: const TextStyle(color: blue),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 14),
    ],
  );
}

class RunDialog extends StatefulWidget {
  final Library l;
  final int route;
  const RunDialog(this.l, this.route, {super.key});
  @override
  State<RunDialog> createState() => _RunDialogState();
}

class _RunDialogState extends State<RunDialog>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late Sprint run = Sprint(widget.route);
  late final layout = challenge(widget.l.saved.total);
  bool variant = false;
  late final Ticker ticker;
  final focus = FocusNode();
  bool paused = true;
  double last = 0;
  late int high = widget.l.prefs['run${widget.route}'] ?? 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker((elapsed) {
      final t = elapsed.inMicroseconds / 1e6;
      if (t - last < (widget.l.prefs['eco'] == true ? .033 : .015)) return;
      setState(() => run.tick(min(.1, t - last)));
      last = t;
      if (run.done) {
        ticker.stop();
        paused = true;
        if (run.score > high) {
          high = run.score;
          attempt(
            context,
            () => widget.l.personalBest('run${widget.route}', high),
          );
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !paused) toggle();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    focus.dispose();
    super.dispose();
  }

  void toggle() {
    if (paused) {
      if (run.done) run = Sprint(widget.route, layout: variant ? layout : 0);
      last = 0;
      ticker.start();
      focus.requestFocus();
    } else {
      ticker.stop();
    }
    setState(() => paused = !paused);
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: const Color(0xff101827),
    insetPadding: const EdgeInsets.all(16),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 960, maxHeight: 620),
      child: Focus(
        focusNode: focus,
        autofocus: true,
        onKeyEvent: (_, e) {
          if (e is! KeyDownEvent) return KeyEventResult.ignored;
          final key = e.logicalKey;
          if (key == LogicalKeyboardKey.space)
            toggle();
          else if (!paused &&
              (key == LogicalKeyboardKey.arrowLeft ||
                  key == LogicalKeyboardKey.keyA)) {
            run.move(run.lane - 1);
          } else if (!paused &&
              (key == LogicalKeyboardKey.arrowRight ||
                  key == LogicalKeyboardKey.keyD)) {
            run.move(run.lane + 1);
          } else {
            return KeyEventResult.ignored;
          }
          return KeyEventResult.handled;
        },
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      courses[widget.route],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  Text(
                    '${(30 - run.time).ceil()} 秒      ${run.score} 分     连击 ×${run.combo}      最高 $high',
                    style: digits,
                  ),
                  IconButton(
                    tooltip: paused ? '继续' : '暂停',
                    onPressed: toggle,
                    icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                  ),
                  const CloseButton(),
                ],
              ),
            ),
            LinearProgressIndicator(
              value: run.time / 30,
              color: _tints[widget.route],
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LayoutBuilder(
                    builder: (_, b) => GestureDetector(
                      onTapDown: (e) {
                        if (!paused) {
                          focus.requestFocus();
                          run.move(
                            (3 * e.localPosition.dx / b.maxWidth).floor(),
                          );
                        }
                      },
                      child: CustomPaint(painter: Track(widget.route, run)),
                    ),
                  ),
                  if (!paused && run.time - run.impact < .42)
                    IgnorePointer(
                      child: Align(
                        alignment: const Alignment(0, -.48),
                        child: Text(
                          run.feedback,
                          style: const TextStyle(
                            shadows: [Shadow(blurRadius: 8)],
                            fontSize: 25,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  if (paused)
                    ColoredBox(
                      color: const Color(0xa5081124),
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                run.done
                                    ? '冲刺完成   ${run.score} 分'
                                    : run.time == 0
                                    ? '余烬冲刺'
                                    : '已暂停',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (run.time == 0 && layout > 0)
                                Wrap(
                                  spacing: 10,
                                  children: [
                                    for (final choice in [false, true])
                                      ChoiceChip(
                                        label: Text(
                                          choice ? '挑战布局 #$layout' : '标准布局',
                                        ),
                                        selected: variant == choice,
                                        onSelected: (_) => setState(() {
                                          variant = choice;
                                          run = Sprint(
                                            widget.route,
                                            layout: variant ? layout : 0,
                                          );
                                        }),
                                      ),
                                  ],
                                ),
                              Text(
                                run.done
                                    ? '水晶 ${run.crystals} / ${run.gates.length}     最长连击 ${run.best}     撞击 ${run.hits} 次'
                                    : '收集蓝色水晶，避开红色路障。每 5 连击可获得一层护盾。',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              FilledButton(
                                onPressed: toggle,
                                child: Text(
                                  run.done
                                      ? '再来一局'
                                      : run.time == 0
                                      ? '开始冲刺'
                                      : '继续冲刺',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                '← → 或 A / D 换道    ·    点击左、中、右侧选道    ·    空格暂停',
                style: TextStyle(color: muted),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class Track extends CustomPainter {
  final int route;
  final Sprint? game;
  Track(this.route, [this.game]);
  @override
  bool shouldRepaint(Track old) => game != null || route != old.route;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width,
        h = s.height,
        t = game?.time ?? 0,
        tint = _tints[route],
        p = Paint();
    final horizon = h * .32;
    c.save();
    c.clipRect(Offset.zero & s);
    final sky = const [
      Color(0xff12304e),
      Color(0xff671e42),
      Color(0xff1a1644),
    ][route];
    p.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [sky, tint, sky],
      stops: const [0, .39, 1],
    ).createShader(Offset.zero & s);
    c.drawRect(Offset.zero & s, p);
    p.shader = null;
    if (route == 2) {
      for (int i = 0; i < 100; i++) {
        final a = i / 100,
            y = h * (.15 + .07 * sin(8 * a + t) + .035 * cos(11 * a + t * .7));
        c.drawRect(
          Rect.fromLTWH(a * w, 0, w / 100 + 1, y),
          p
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Color.lerp(
                  const Color(0x8856ffc6),
                  const Color(0x884ce8ff),
                  a,
                )!,
              ],
            ).createShader(Rect.fromLTWH(0, 0, w, y)),
        );
      }
      p.shader = null;
    }
    for (int i = 0; i < 60; i++)
      c.drawCircle(
        Offset(w * (i * .618 % 1), h * (i * .293 % .29)),
        i % 3 * .55,
        p..color = Colors.white60,
      );
    c.drawCircle(
      Offset(w * .5, h * .215),
      h * .105,
      p..color = const Color(0xffffe9bb),
    );
    for (int j = 0; j < 3; j++) {
      final f = Path()..moveTo(0, h);
      for (int i = 0; i <= 80; i++) {
        final x = i / 80;
        f.lineTo(
          w * x,
          h *
              (.29 +
                  .055 * j +
                  (.12 * sin(x * 18 + 4 * j) + .046 * sin(x * 65 + j) - .08) *
                      (x - .5).abs() *
                      2),
        );
      }
      c.drawPath(
        f
          ..lineTo(w, h)
          ..close(),
        p..color = Color.lerp(sky, const Color(0xff081422), j * .36)!,
      );
    }
    if (route == 0) {
      for (int i = 0; i < 46; i++) {
        final f = (i / 46 - t * .006) % 1;
        if ((f - .5).abs() < .12) continue;
        final x = f * w, y = h * (.42 + .025 * sin(i * 22));
        final size = h * (.12 + .09 * cos(7 * i));
        for (int j = 0; j < 3; j++) {
          final base = y - j * size * .26, r = (.32 - j * .06) * size;
          c.drawPath(
            Path()
              ..moveTo(x - r, base)
              ..lineTo(x, base - size * .64)
              ..lineTo(x + r, base)
              ..close(),
            p
              ..color = j == 0
                  ? const Color(0xff081828)
                  : const Color(0xff113442),
          );
        }
      }
    } else if (route == 1) {
      for (int i = 0; i < 65; i++) {
        final o = Offset(
          (i * 137 + t * 18) % w,
          h * (.9 - ((i * .13 + t * .18) % .8)),
        );
        c.drawCircle(
          o,
          (1 + i % 3) * h / 600,
          p..color = i.isEven ? Colors.orangeAccent : Colors.redAccent,
        );
      }
    }
    Offset pt(double lane, double z) => Offset(
      w * (.5 + (lane - 1) * (.036 + .294 * z)),
      horizon + h * .48 * z,
    );
    void line(Offset a, Offset b, Color color, double width) => c.drawLine(
      a,
      b,
      p
        ..color = color
        ..strokeWidth = width,
    );
    for (int i = 0; i < 3; i++) {
      final left = i - .5, right = i + .5;
      final path = Path()..moveTo(pt(left, 0).dx, horizon);
      for (final v in [pt(right, 0), pt(right, 1.55), pt(left, 1.55)]) {
        path.lineTo(v.dx, v.dy);
      }
      c.drawPath(
        path..close(),
        p
          ..color = i == game?.lane
              ? tint.withValues(alpha: .27)
              : const Color(0xff18283f),
      );
    }
    for (int i = 0; i < 16; i++) {
      final z = pow(((i + t * 5) % 16) / 16, 2) * 1.55;
      line(pt(-.5, z), pt(2.5, z), tint.withValues(alpha: .24), 1 + z);
      for (final k in [-.59, 2.59]) {
        final o = pt(k, z);
        line(o, o - Offset(0, h * .16 * z), tint, h * .014 * z);
        c.drawCircle(
          o - Offset(0, h * .16 * z),
          h * .016 * z,
          p..color = Colors.white,
        );
      }
    }
    for (final i in [-.5, .5, 1.5, 2.5])
      line(pt(i, 0), pt(i, 1.55), tint, i == .5 || i == 1.5 ? 1 : 3);
    void pair(int gem, int rock, double z) {
      final r = (.24 + .76 * z) * h * .053;
      final a = pt(gem.toDouble(), z) - Offset(0, r);
      final b = pt(rock.toDouble(), z) - Offset(0, r * .65);
      c.drawCircle(a, r * 1.5, p..color = const Color(0x442de3ff));
      final shape = Path()
        ..moveTo(a.dx, a.dy - r)
        ..relativeLineTo(r * .68, r)
        ..relativeLineTo(-r * .68, r)
        ..relativeLineTo(-r * .68, -r)
        ..close();
      c.drawPath(shape, p..color = const Color(0xff4ff6ff));
      c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy - r)
          ..relativeLineTo(r * .68, r)
          ..relativeLineTo(-r * .68, r)
          ..close(),
        p..color = const Color(0xff229bff),
      );
      c.drawCircle(
        a - Offset(.1 * r, .25 * r),
        r * .2,
        p..color = Colors.white,
      );
      c.drawRect(
        Rect.fromCenter(center: b, width: r * 3, height: r * 1.3),
        p..color = const Color(0xfff54555),
      );
      for (int i = -1; i <= 1; i++)
        line(
          b + Offset((i - .28) * r, .46 * r),
          b + Offset((i + .28) * r, -.46 * r),
          const Color(0xffffdba3),
          r * .29,
        );
    }

    if (game == null) {
      pair(0, 1, .71);
      pair(2, 0, .33);
    } else {
      for (final g in game!.gates.reversed) {
        final dt = g.at - t;
        if (dt > 0 && dt <= 2.25)
          pair(g.gem, g.rock, pow(1 - dt / 2.25, 1.7).toDouble());
      }
      final o = pt(game!.position, 1), u = h * .013;
      c.drawOval(
        Rect.fromCenter(center: o, width: u * 12, height: u * 2.3),
        p..color = Colors.black45,
      );
      for (final sign in [-1, 1]) {
        final foot =
            o +
            Offset(sign * (2 + sin(16 * t)) * u, -u * (1 + sign * cos(16 * t)));
        line(foot, foot + Offset(0, 2 * u), const Color(0xff101629), u * 2.5);
        line(
          foot + Offset(0, 2 * u),
          foot + Offset(0, 5 * u + sin(t * 19) * u),
          tint.withValues(alpha: .65),
          u,
        );
      }
      final age = t - game!.impact;
      if (age < .4)
        for (int i = 0; i < 12; i++) {
          final v = Offset(cos(i * pi / 6), sin(i * pi / 6));
          final a = o - Offset(0, u * 5) + v * (u * (5 + age * 23));
          line(
            a,
            a + v * u * 2,
            game!.feedback.startsWith('撞击')
                ? Colors.redAccent
                : Colors.cyanAccent,
            2,
          );
        }
      if (game!.shield)
        c.drawCircle(
          o - Offset(0, u * 7),
          u * 11,
          p
            ..color = const Color(0xaa84f8ff)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      p.style = PaintingStyle.fill;
      const palette = {
        'd': 0xff101629,
        'g': 0xffd8eaff,
        'f': 0xffffbc82,
        'a': 0xff30d6fa,
        'r': 0xffff5847,
        'h': 0xffffe994,
      };
      for (int y = 0; y < heroSprite.length; y++)
        for (int x = 0; x < heroSprite[y].length; x++) {
          final col = palette[heroSprite[y][x]];
          if (col != null)
            c.drawRect(
              Rect.fromLTWH(
                o.dx + (x - 6) * u,
                o.dy + (y - 14) * u + sin(t * 17) * 2,
                u + .4,
                u + .4,
              ),
              p..color = Color(col),
            );
        }
    }
    c.restore();
  }
}
