import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../data/season_style.dart';

extension SeasonArt on SeasonStyle {
  Color get tint => HSVColor.fromAHSV(
    1,
    (seed * 137 + tier * 17 + 165) % 360.0,
    .52,
    1,
  ).toColor();
  Color get shadow => Color.lerp(const Color(0xff080f20), tint, .16)!;
  IconData get icon => switch (slot) {
    Slot.frame => Icons.account_circle_outlined,
    Slot.profile => Icons.landscape_outlined,
    Slot.focus => Icons.timer_outlined,
    Slot.library => Icons.palette_outlined,
  };
}

class Sky extends CustomPainter {
  final SeasonStyle item;
  Sky(this.item);
  @override
  bool shouldRepaint(Sky old) => old.item.id != item.id;
  @override
  void paint(Canvas c, Size s) {
    if (s.isEmpty) return;
    final rect = Offset.zero & s;
    c.clipRect(rect);
    final w = s.width, h = s.height, ink = item.tint;
    final rng = Random(item.seed + item.tier);
    final sun = item.tier == 6 || item.tier == 7;
    final orbit = item.tier == 9;
    final focus = item.slot == Slot.focus;
    final center = Offset(w * (focus ? .5 : .70), h * (focus ? .5 : .4));
    final r = min(w * .19, h * (focus ? .38 : .3));
    c.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(focus ? 0 : .4, 0),
          radius: .84,
          colors: [
            Color.lerp(item.shadow, ink, .35)!,
            item.shadow,
            const Color(0xff070d19),
          ],
        ).createShader(rect),
    );
    for (int i = 0; i < 170; i++) {
      c.drawCircle(
        Offset(w * rng.nextDouble(), h * rng.nextDouble()),
        rng.nextDouble() * 1.3,
        Paint()..color = Colors.white.withAlpha(45 + rng.nextInt(128)),
      );
    }
    if (orbit || sun) {
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(orbit ? -.29 : 0);
      c.drawCircle(
        Offset.zero,
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [ink.withAlpha(focus ? 75 : 225), item.shadow],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
      );
      if (orbit) {
        for (int i = 0; i < 7; i++) {
          c.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: r * (3 + i * .21),
              height: r * (.44 + i * .045),
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = i == 2 ? 4 : 1
              ..color = ink.withAlpha(135),
          );
        }
      } else {
        for (int i = 0; i < 60; i++) {
          c.rotate(pi / 30);
          c.drawLine(
            Offset(0, r * 1.05),
            Offset(0, r * (i % 5 == 0 ? 1.15 : 1.08)),
            Paint()
              ..color = ink.withAlpha(130)
              ..strokeWidth = 1.5,
          );
        }
      }
      c.restore();
    } else {
      for (int i = 0; i < 34; i++) {
        final path = Path();
        for (int j = 0; j <= 100; j++) {
          final y =
              h *
              (.31 +
                  .12 * sin(j * .085 + i * .05) +
                  .004 * i +
                  .08 * cos(j * .13));
          if (j == 0) {
            path.moveTo(0, y);
          } else {
            path.lineTo(j * w / 100, y);
          }
        }
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = ink.withAlpha(44 - i),
        );
      }
    }
    for (int i = 0; i < 4; i++) {
      final p = Path()..moveTo(0, h);
      for (int j = 0; j <= 90; j++) {
        p.lineTo(
          w * j / 90,
          h *
              (.70 +
                  i * .072 +
                  .065 * sin(j * .13 + i * 2) +
                  .032 * cos(j * .27) +
                  rng.nextDouble() * .023),
        );
      }
      p.lineTo(w, h);
      p.close();
      c.drawPath(
        p,
        Paint()
          ..color = Color.lerp(item.shadow, const Color(0xff060d19), i * .26)!,
      );
    }
    c.drawRect(
      rect,
      Paint()
        ..shader =
            (focus
                    ? const RadialGradient(
                        colors: [Color(0xcd06101a), Color(0x1106101a)],
                      )
                    : const LinearGradient(
                        colors: [
                          Color(0xb3071220),
                          Color(0x44071220),
                          Color(0x9a071220),
                        ],
                      ))
                .createShader(rect),
    );
  }
}

class Framed extends StatefulWidget {
  final SeasonStyle item;
  final Widget child;
  final bool eco;
  const Framed(this.item, this.child, {this.eco = false, super.key});
  @override
  State<Framed> createState() => _FrameState();
}

class _FrameState extends State<Framed> with SingleTickerProviderStateMixin {
  late final spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );
  @override
  void dispose() {
    spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.eco || MediaQuery.disableAnimationsOf(context)) {
      spin.stop();
    } else if (!spin.isAnimating) {
      spin.repeat();
    }
    return RepaintBoundary(
      child: CustomPaint(
        foregroundPainter: _Ring(widget.item, spin),
        child: Padding(padding: const EdgeInsets.all(10), child: widget.child),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  final SeasonStyle item;
  final Animation<double> spin;
  _Ring(this.item, this.spin) : super(repaint: spin);
  @override
  bool shouldRepaint(_Ring old) => item.id != old.item.id;
  @override
  void paint(Canvas c, Size s) {
    final color = item.tint, r = s.shortestSide / 2 - 7;
    c.translate(s.width / 2, s.height / 2);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    c.drawCircle(Offset.zero, r - 2, pen);
    if (item.tier == 10) {
      for (final k in [-1.0, 1.0]) {
        for (int i = 0; i < 3; i++) {
          c.drawLine(
            Offset(k * (r - 1), i * 5.0),
            Offset(k * (r + 7 - i * 2), -10 + i * 8.0),
            pen..strokeWidth = 3,
          );
        }
      }
    }
    c.rotate(spin.value * pi * 2);
    final n = item.tier == 1
        ? 2
        : item.tier == 5
        ? 6
        : 4;
    for (int i = 0; i < n; i++) {
      c.rotate(2 * pi / n);
      c.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r + 2),
        0,
        pi * 1.5 / n,
        false,
        pen..strokeWidth = 2,
      );
      final p = Offset(r + 2, 0);
      c.drawCircle(p, 5, Paint()..color = color.withAlpha(80));
      c.drawCircle(p, 2.4, Paint()..color = Colors.white);
      if (item.tier != 1)
        c.drawLine(
          p - const Offset(0, 5),
          p + const Offset(0, 5),
          pen..strokeWidth = 1,
        );
    }
  }
}
