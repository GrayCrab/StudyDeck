import 'dart:math';
import 'package:material_ui/material_ui.dart';

const palettes = [
  (0xfffca953, 'CIRCUITS'),
  (0xff4de1ff, 'ALGORITHM'),
  (0xff5bedb6, 'STRUCTURES'),
  (0xffb599ff, 'ALGEBRA'),
  (0xff72aaff, 'CALCULUS'),
  (0xffff9b84, 'LANGUAGE'),
  (0xffffd774, 'SCIENCE'),
];
int subjectStyle(String name) {
  final i = [
    '电子|电路|模电|数电',
    'acm|算法|竞赛|代码|程序',
    '数据结构|网络|图论',
    '线性|代数|矩阵',
    '数学|高数|微积',
    '英语|阅读|单词|语文',
    '物理|化学',
  ].indexWhere((s) => RegExp(s, caseSensitive: false).hasMatch(name));
  return i < 0
      ? name.runes.fold<int>(0, (v, r) => (v * 31 + r) % palettes.length)
      : i;
}

Color accent(String name) => Color(palettes[subjectStyle(name)].$1);

class SubjectArt extends CustomPainter {
  final int style;
  final bool wide;
  SubjectArt(String name, this.wide) : style = subjectStyle(name);
  @override
  bool shouldRepaint(SubjectArt old) => style != old.style || wide != old.wide;
  @override
  void paint(Canvas c, Size size) {
    final ink = Color(palettes[style].$1);
    final rect = Offset.zero & size;
    c.clipRect(rect);
    c.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(wide ? 0.52 : 0, 0),
          radius: wide ? 0.56 : .85,
          colors: [
            Color.lerp(const Color(0xff0a1423), ink, .39)!,
            const Color(0xff0d1828),
          ],
        ).createShader(rect),
    );
    final scale = wide
        ? min(size.width / 490, size.height / 240)
        : min(size.width / 220, size.height / 238);
    if (scale <= 0) return;
    c.translate(size.width * (wide ? 0.76 : .5), size.height * .49);
    c.scale(scale);
    Paint fill(double a) => Paint()..color = ink.withValues(alpha: a);
    Paint pen(double a, [double w = 1]) => fill(a)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round;
    void path(List<Offset> points, Paint p) =>
        c.drawPath(Path()..addPolygon(points, false), p);
    const o = Offset.zero;
    for (int x = -24; x <= 12; x++) {
      for (int y = -10; y <= 10; y++) {
        c.drawCircle(Offset(x * 18, y * 18), .85, fill(.21));
      }
    }
    for (final r in [91.0, 100.0, 146.0]) {
      c.drawCircle(o, r, pen(.21));
    }
    for (int j = 0; j < 60; j++) {
      c.rotate(pi / 30);
      c.drawLine(
        const Offset(0, 94),
        Offset(0, j % 5 == 0 ? 100 : 96),
        pen(.5),
      );
    }
    void node(Offset p, double r) {
      c.drawCircle(p, r + 3, Paint()..color = const Color(0xff122030));
      c.drawCircle(p, r, pen(.95, 2));
      c.drawCircle(p, r * .48, fill(.98));
    }

    switch (style) {
      case 0:
        for (int i = 0; i < 4; i++) {
          c.rotate(pi / 2);
          for (int j = -3; j <= 3; j++) {
            final x = j * 10.0;
            final end = Offset(x * 3, 112.0 + 18 * j.abs());
            path([
              Offset(x, 42),
              Offset(x, 55),
              Offset(x * 3, 55 + x.abs() * 2),
              end,
            ], pen(.65, 1.6));
            node(Offset(x * 2, 55 + x.abs()), 2);
          }
        }
        for (final r in [44.0, 35.0, 23.0]) {
          final box = RRect.fromRectAndRadius(
            Rect.fromCircle(center: o, radius: r),
            const Radius.circular(5),
          );
          c.drawRRect(box, fill(.13));
          c.drawRRect(box, pen(.96, 2));
        }
        for (int i = -1; i <= 1; i++) {
          for (int j = -1; j <= 1; j++) {
            c.drawRect(
              Rect.fromCenter(
                center: Offset(i * 12, j * 12),
                width: 8,
                height: 8,
              ),
              fill(.8),
            );
          }
        }
      case 1:
        for (final k in [-1.0, 1.0]) {
          path([
            Offset(42 * k, -42),
            Offset(75 * k, -42),
            Offset(68 * k, -13),
            Offset(36 * k, 7),
          ], pen(.88, 5));
        }
        final cup = Path()
          ..moveTo(-48, -56)
          ..lineTo(48, -56)
          ..quadraticBezierTo(44, 26, 0, 30)
          ..quadraticBezierTo(-44, 26, -48, -56)
          ..close();
        c.drawPath(cup, fill(.26));
        c.drawPath(cup, pen(1, 4));
        c.drawLine(const Offset(0, 30), const Offset(0, 54), pen(1, 7));
        path(const [
          Offset(-36, 64),
          Offset(-26, 52),
          Offset(26, 52),
          Offset(36, 64),
          Offset(-36, 64),
        ], pen(1, 4));
        for (final k in [-1.0, 1.0]) {
          path([
            Offset(14 * k, -30),
            Offset(26 * k, -19),
            Offset(14 * k, -8),
          ], pen(1, 4));
        }
        c.drawLine(const Offset(5, -35), const Offset(-5, -4), pen(1, 4));
      case 2:
        const tree = [
          Offset(0, -65),
          Offset(-44, -10),
          Offset(44, -10),
          Offset(-74, 48),
          Offset(-23, 48),
          Offset(23, 48),
          Offset(74, 48),
        ];
        for (int i = 1; i < tree.length; i++) {
          c.drawLine(tree[(i - 1) ~/ 2], tree[i], pen(.84, 3));
        }
        for (final p in tree) {
          node(p, p.dy < 0 ? 14 : 10);
        }
      case 3:
        for (int i = 0; i < 3; i++) {
          c.rotate(2 * pi / 3);
          const a = Offset(67, -38), b = Offset(-67, -38), d = Offset(0, -76);
          path([o, a, d, b, o], fill(.12 + i * .13));
          for (int j = 0; j <= 4; j++) {
            c.drawLine(a * (j / 4), b + a * (j / 4), pen(.94, 1.6));
            c.drawLine(b * (j / 4), a + b * (j / 4), pen(.94, 1.6));
          }
        }
      case 4:
        for (int i = -10; i <= 10; i++) {
          path([
            for (int j = -120; j <= 120; j += 2)
              Offset(j.toDouble(), sin(j * .038 + i * .12) * 49 + i * 3),
          ], pen(1 - i.abs() * .075, i == 0 ? 3 : 1));
        }
      case 5:
        for (final k in [-1.0, 1.0]) {
          for (int i = 0; i <= 3; i++) {
            final p = Path()
              ..moveTo(0, 58)
              ..lineTo(k * (82 - i * 7), 36 - i * 10)
              ..lineTo(k * (82 - i * 7), -46 - i * 8)
              ..lineTo(0, -18)
              ..close();
            c.drawPath(p, fill(.12));
            c.drawPath(p, pen(.91, 2));
          }
        }
      default:
        for (int i = 0; i < 3; i++) {
          c.rotate(pi / 3);
          c.drawOval(
            Rect.fromCenter(center: o, width: 166, height: 58),
            pen(.88, 2),
          );
          node(const Offset(83, 0), 5);
        }
        node(o, 14);
    }
  }
}
