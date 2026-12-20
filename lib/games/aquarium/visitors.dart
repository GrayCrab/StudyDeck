import 'dart:math';
import 'package:material_ui/material_ui.dart';

const hues = [
  0xff64e7be,
  0xffff958c,
  0xff73ddff,
  0xff6fa8ff,
  0xffffc85b,
  0xffb590fc,
  0xffbde4ff,
  0xffffd776,
];
Offset position(Size s, double t, int id) => Offset(
  s.width * (.5 + .34 * sin(t * .44 + id)),
  s.height * (.43 + .17 * sin(t * .91 + id * .7)),
);
double radius(Size s) => min(66, s.shortestSide * .18);
int rating(double d) => d <= .27
    ? 3
    : d <= .55
    ? 2
    : d <= 1
    ? 1
    : 0;

class VisitorArt extends CustomPainter {
  final int id;
  final double t;
  VisitorArt(this.id, [this.t = 0]);
  @override
  bool shouldRepaint(VisitorArt old) => old.id != id || old.t != t;
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.translate(s.width / 2, s.height / 2);
    c.scale(s.shortestSide / 128);
    final p = Paint(),
        tint = Color(hues[id]),
        dark = Color.lerp(tint, const Color(0xff0a1843), .67)!;
    final wave = sin(t * 3);
    void oval(double x, double y, double w, double h, Color col) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        p..color = col,
      );
    }

    void shell(Path path) {
      p.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, tint, dark],
        stops: const [0, .33, 1],
      ).createShader(path.getBounds());
      c.drawPath(path, p);
      p
        ..shader = null
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white54;
      c.drawPath(path, p);
      p.style = PaintingStyle.fill;
    }

    void eye(double x, double y) {
      oval(x, y, 10, 11, const Color(0xff101c3b));
      oval(x + 1, y - 2, 4, 4, Colors.white);
      oval(x - 5, y + 6, 9, 4, const Color(0x99ff927c));
    }

    p.shader = RadialGradient(
      colors: [tint.withValues(alpha: .42), Colors.transparent],
    ).createShader(const Rect.fromLTWH(-64, -64, 128, 128));
    c.drawCircle(Offset.zero, 64, p);
    p.shader = null;
    switch (id % 4) {
      case 0:
        oval(-9, 8, 71, 31, tint);
        oval(32, 2, 37, 29, tint);
        shell(
          Path()
            ..moveTo(-46, 5)
            ..cubicTo(-39, -45, 13, -40, 24, 5)
            ..quadraticBezierTo(-10, 15, -46, 5),
        );
        for (int i = 0; i < 3; i++) {
          final x = i * 17.0 - 28;
          oval(x, i == 1 ? -15 : -9, 14, 15, dark.withValues(alpha: .55));
        }
        for (final x in [-29.0, 12.0]) {
          c.save();
          c.translate(x, 12);
          c.rotate(wave * .42 + .55);
          oval(0, 12, 14, 32, tint);
          c.restore();
        }
        eye(38, 0);
      case 1:
        for (int i = -3; i <= 3; i++) {
          final x = i * 9.0;
          c.drawPath(
            Path()
              ..moveTo(x, 6)
              ..cubicTo(
                x + wave * 16,
                28,
                x - wave * 17,
                40,
                x * 1.4,
                33 + 7 * sin(i + t * 4),
              ),
            p
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = 9
              ..color = i.isEven ? tint : dark,
          );
        }
        p.style = PaintingStyle.fill;
        shell(Path()..addOval(const Rect.fromLTWH(-35, -43, 70, 65)));
        eye(-14, -4);
        eye(14, -4);
        oval(0, 4, 9, 5, dark);
      case 2:
        c.drawPath(
          Path()
            ..moveTo(-15, 1)
            ..quadraticBezierTo(-39, 20 * wave, -65, 6),
          p
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = tint,
        );
        p.style = PaintingStyle.fill;
        for (final k in [-1, 1]) {
          c.save();
          c.scale(1, k.toDouble());
          shell(
            Path()
              ..moveTo(-28, 1)
              ..lineTo(-40, -44 - wave * 11)
              ..quadraticBezierTo(27, -30, 44, 1)
              ..close(),
          );
          c.restore();
        }
        oval(12, 0, 61, 29, tint);
        eye(29, -5);
      default:
        c.save();
        c.translate(-31, 2);
        c.rotate(wave * .38);
        shell(
          Path()
            ..moveTo(5, 5)
            ..quadraticBezierTo(-30, 3, -30, -24)
            ..lineTo(-14, -10)
            ..lineTo(-3, -29)
            ..close(),
        );
        c.restore();
        shell(
          Path()
            ..moveTo(-43, -4)
            ..cubicTo(-4, -43, 54, -35, 50, 3)
            ..cubicTo(48, 37, -13, 38, -43, -4),
        );
        oval(13, 15, 63, 19, Colors.white60);
        eye(33, -4);
        oval(-8, 15 + wave * 4, 29, 14, tint);
        for (int i = 0; i < 3; i++)
          oval(9 + i * 6, -36.0 - 9 * sin(2 * t + i), 4, 5, Colors.white70);
    }
    if (id >= 4)
      for (int i = 0; i < 5; i++) {
        final x = -23.0 + 9 * i, y = -12.0 + sin(i * 3.7) * 7;
        oval(x, y, 3, 8, Colors.white);
        oval(x, y, 8, 3, Colors.white);
      }
    c.restore();
  }
}

void reef(Canvas c, Size size, double t, bool night) {
  final p = Paint(), w = size.width, h = size.height;
  for (int j = 0; j < 2; j++) {
    final path = Path()..moveTo(0, h);
    for (int i = 0; i <= 48; i++) {
      path.lineTo(
        w * i / 48,
        h * (.72 + .14 * j + .06 * sin(i * .44 + j) + .043 * sin(1.2 * i)),
      );
    }
    c.drawPath(
      path
        ..lineTo(w, h)
        ..close(),
      p..color = j == 0 ? const Color(0x99205168) : const Color(0xff0b243c),
    );
  }
  for (int i = 0; i < 32; i++) {
    final f = i / 31, a = (f - .5).abs() * 1.8;
    final x = f * w, y = h * (1 - (.14 + .26 * a) * (.7 + .3 * sin(i * 7)));
    final sway = sin(i + t * .8) * 6;
    c.drawPath(
      Path()
        ..moveTo(x, h)
        ..quadraticBezierTo(x + 18, y + 12, x + sway, y),
      p
        ..color = i % 3 == 1 ? const Color(0xff318987) : const Color(0xff12616b)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    p.style = PaintingStyle.fill;
    for (int k = 0; k < 6; k++) {
      final u = k / 6;
      c.save();
      c.translate(x + sway * (1 - u) + 30 * u * (1 - u), y + (h - y) * u);
      c.rotate(k.isEven ? -.74 : .74);
      c.drawOval(
        Rect.fromLTWH(-4, -15, 8, 17),
        p
          ..color = Color.lerp(
            const Color(0xff0d5464),
            night ? const Color(0xff7f91ef) : const Color(0xff6ad7ae),
            1 - u,
          )!,
      );
      c.restore();
    }
  }
}
