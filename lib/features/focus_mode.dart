import '../data/season_style.dart';
import 'season_art.dart';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../domain/time.dart';
import 'common.dart';

const fullScreenChannel = MethodChannel('studydeck/fullscreen');

class FocusMode extends StatefulWidget {
  final bool intro, running;
  final SeasonStyle? skin;
  final String subject;
  final int elapsed;
  final VoidCallback leave, toggle, finish;
  const FocusMode({
    super.key,
    this.skin,
    required this.intro,
    required this.running,
    required this.subject,
    required this.elapsed,
    required this.leave,
    required this.toggle,
    required this.finish,
  });
  @override
  State<FocusMode> createState() => _FocusModeState();
}

class _FocusModeState extends State<FocusMode>
    with SingleTickerProviderStateMixin {
  late final AnimationController opening;
  bool native = false;
  @override
  void initState() {
    super.initState();
    opening = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2650),
      value: widget.intro ? 0 : 1,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      native = true;
      try {
        await fullScreenChannel.invokeMethod('enter');
      } on PlatformException {
        if (mounted) message(context, '无法全屏，已进入窗口专注模式');
      } on MissingPluginException {
        native = false;
      }
      if (mounted && !opening.isCompleted) opening.forward();
    });
  }

  @override
  void dispose() {
    if (native) fullScreenChannel.invokeMethod('leave');
    opening.dispose();
    super.dispose();
  }

  void skip() {
    opening.value = 1;
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): widget.leave,
      const SingleActivator(LogicalKeyboardKey.space): () =>
          opening.isCompleted ? widget.toggle() : skip(),
    },
    child: Focus(
      autofocus: true,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: AnimatedBuilder(
          animation: opening,
          child: scene(),
          builder: (c, scene) {
            final v = opening.value;
            if (v >= 1) return scene!;
            final pop = const Interval(
              .18,
              .43,
              curve: Curves.easeOutBack,
            ).transform(v);
            final fade =
                const Interval(.18, .29).transform(v) *
                (1 - const Interval(.61, .77).transform(v));
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: skip,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (v > .74)
                    IgnorePointer(
                      child: Opacity(
                        opacity: const Interval(
                          .74,
                          1,
                          curve: Curves.easeOut,
                        ).transform(v),
                        child: scene,
                      ),
                    ),
                  if (fade > 0)
                    Opacity(
                      opacity: fade,
                      child: Center(
                        child: Transform.scale(
                          scale: .74 + .26 * pop,
                          child: const FittedBox(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.layers_rounded,
                                  color: blue,
                                  size: 100,
                                  shadows: [
                                    Shadow(
                                      color: Color(0x8066c0f4),
                                      blurRadius: 42,
                                    ),
                                  ],
                                ),
                                Text(
                                  'StudyDeck',
                                  style: TextStyle(
                                    fontSize: 44,
                                    letterSpacing: -1.2,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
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
            );
          },
        ),
      ),
    ),
  );
  Widget scene() => Stack(
    fit: StackFit.expand,
    children: [
      if (widget.skin == null)
        const RepaintBoundary(child: CustomPaint(painter: _Summit()))
      else
        RepaintBoundary(child: CustomPaint(painter: Sky(widget.skin!))),
      SafeArea(
        child: LayoutBuilder(
          builder: (context, b) {
            final compact = b.maxHeight < 470;
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 8 : 24,
                    vertical: compact ? 0 : 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.layers_rounded, color: blue),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'StudyDeck',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '退出专注模式，保留计时 (Esc)',
                        onPressed: widget.leave,
                        icon: const Icon(
                          Icons.fullscreen_exit_rounded,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: b.maxWidth.clamp(320, 1100).toDouble(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  widget.running
                                      ? Icons.circle
                                      : Icons.pause_circle_filled,
                                  size: 10,
                                  color: widget.running
                                      ? (widget.skin?.tint ?? blue)
                                      : gold,
                                ),
                                const SizedBox(width: 9),
                                Text(
                                  widget.running ? '专注学习中' : '已暂停',
                                  style: TextStyle(
                                    color: widget.running
                                        ? (widget.skin?.tint ?? blue)
                                        : gold,
                                    letterSpacing: 3,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                              ),
                              child: Text(
                                widget.subject,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  clock(widget.elapsed),
                                  style: digits.copyWith(
                                    color: widget.skin?.tint ?? Colors.white,
                                    fontSize: 158,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: 4,
                                    height: 1.32,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(136, 52),
                                    backgroundColor: widget.skin?.tint ?? blue,
                                    foregroundColor: _ink,
                                  ),
                                  onPressed: widget.toggle,
                                  icon: Icon(
                                    widget.running
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                  ),
                                  label: Text(widget.running ? '暂停' : '继续'),
                                ),
                                const SizedBox(width: 16),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(136, 52),
                                    foregroundColor: Colors.white,
                                    backgroundColor: const Color(0x66132637),
                                    side: const BorderSide(
                                      color: Colors.white38,
                                    ),
                                  ),
                                  onPressed: widget.finish,
                                  icon: const Icon(Icons.stop_rounded),
                                  label: const Text('结束学习'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (!compact)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 28),
                    child: Text(
                      '空格   暂停 / 继续        ·        Esc   返回学习库',
                      style: const TextStyle(
                        color: Color(0xffb1c6d8),
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ],
  );
}

const _ink = Color(0xff091422);

class _Summit extends CustomPainter {
  const _Summit();
  @override
  bool shouldRepaint(_Summit old) => false;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, rect = Offset.zero & s, r = Random(145);
    final p = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xff050b17),
          Color(0xff11253e),
          Color(0xff30678f),
          Color(0xffdfa384),
          _ink,
        ],
        stops: [0, .56, .79, .89, 1],
      ).createShader(rect);
    c.drawRect(rect, p);
    p.shader = null;
    for (int i = 0; i < 340; i++) {
      final x = r.nextDouble(), y = r.nextDouble() * .82;
      if ((x - .5).abs() < .28 && y > .24 && y < .72) continue;
      c.drawCircle(
        Offset(x * w, y * h),
        .3 + r.nextDouble() * .8,
        p..color = Colors.white.withAlpha(35 + r.nextInt(145)),
      );
    }
    for (int layer = 0; layer < 5; layer++) {
      final path = Path()..moveTo(0, h);
      for (int i = 0; i <= 200; i++) {
        final x = i / 200;
        final y =
            .85 +
            .041 * layer -
            (x - .5).abs() * (.49 - .04 * layer) +
            .032 * sin(x * 21 + layer * 3) +
            .017 * cos(x * 39 + layer) +
            r.nextDouble() * .009;
        path.lineTo(x * w, h * y);
      }
      path.lineTo(w, h);
      c.drawPath(
        path..close(),
        p
          ..color = const [
            Color(0xff295376),
            Color(0xff1d3c5a),
            Color(0xff122c46),
            Color(0xff0e2036),
            _ink,
          ][layer],
      );
    }
  }
}
