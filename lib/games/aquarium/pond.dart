import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import '../../domain/time.dart';
import 'visitors.dart' as reef;

const fishColors = {
  0: Color(0xffff9044),
  10: Color(0xffd0eef3),
  60: Color(0xff59bdff),
  600: Color(0xffb398fa),
  3000: Color(0xffffce60),
};

class Fish {
  double x, y, vx, vy, phase;
  Fish(Random r)
    : x = .2 + r.nextDouble() * .6,
      y = .25 + r.nextDouble() * .45,
      vx = .09,
      vy = 0,
      phase = r.nextDouble() * 6;
  void move(double t, double dt, Offset? target) {
    final dx = target == null
        ? .5 + .37 * sin(t * .25 + phase) - x
        : target.dx - x;
    final dy = target == null
        ? .48 + .24 * cos(t * .44 + phase) - y
        : target.dy - y;
    vx += ((dx * 1.4).clamp(-.16, .16) - vx) * dt * 2;
    vy += ((dy * 1.3).clamp(-.18, .18) - vy) * dt * 2;
    x = (x + vx * dt).clamp(.13, .87);
    y = (y + vy * dt).clamp(.16, .8);
  }
}

class Pond extends StatefulWidget {
  final int? visitor;
  final ValueChanged<int>? photo;
  final int light;
  final int ms;
  final bool eco;
  final List<int> fish;
  final List<String> decorations;
  const Pond(
    this.ms, {
    super.key,
    this.eco = false,
    this.visitor,
    this.photo,
    this.light = 0,
    this.fish = const [0],
    this.decorations = const [],
  });
  @override
  State<Pond> createState() => _PondState();
}

class _PondState extends State<Pond>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final scene = Water();
  late final Ticker ticker;
  int prev = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker((d) {
      final delta = d.inMicroseconds - prev;
      if (delta < (widget.eco ? 65000 : 32000)) return;
      prev = d.inMicroseconds;
      scene.step(min(.08, delta / 1e6));
    })..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive) {
      if (!ticker.isActive) {
        prev = 0;
        ticker.start();
      }
    } else {
      ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (c, b) => GestureDetector(
      onTapUp: (e) {
        if (widget.photo != null && widget.visitor != null) {
          final delta =
              e.localPosition -
              reef.position(b.biggest, scene.t, widget.visitor!);
          widget.photo!(reef.rating(delta.distance / reef.radius(b.biggest)));
          return;
        }
        scene.feed(
          Offset(
            e.localPosition.dx / b.maxWidth,
            e.localPosition.dy / b.maxHeight,
          ),
        );
      },
      child: RepaintBoundary(
        child: CustomPaint(painter: Tank(scene, widget), size: b.biggest),
      ),
    ),
  );
}

class Water extends ChangeNotifier {
  final List<Fish> school = List.generate(6, (i) => Fish(Random(170 + i)));
  double t = 0, fed = -10;
  Offset? food;
  void feed(Offset p) {
    fed = t;
    food = p;
  }

  void step(double dt) {
    t += dt;
    if (t - fed > 4) food = null;
    for (final f in school) {
      f.move(t, dt, food);
    }
    notifyListeners();
  }
}

class Tank extends CustomPainter {
  final Water w;
  final Pond pond;
  Tank(this.w, this.pond) : super(repaint: w);
  @override
  bool shouldRepaint(Tank old) => true;
  @override
  void paint(Canvas c, Size s) {
    final t = w.t, h = s.height, b = s.width, r = Offset.zero & s;
    final decor = pond.decorations;
    final night =
        pond.light == 3 ||
        (pond.light == 0 && (decor.contains('雨夜窗景') || decor.contains('月夜主题')));
    final dusk = pond.light == 2;
    c.clipRect(r);
    final p = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          night
              ? const Color(0xff534980)
              : dusk
              ? const Color(0xffffa265)
              : const Color(0xff39c4c9),
          dusk
              ? const Color(0xff804a69)
              : night
              ? const Color(0xff24285c)
              : const Color(0xff105678),
          const Color(0xff091b30),
        ],
      ).createShader(r);
    c.drawRect(r, p);
    p.shader = null;
    for (int i = 0; i < 10; i++) {
      final x = i * b / 8 + 12 * sin(t + i);
      c.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + b * .065, 0)
          ..lineTo(x - b * .14, h)
          ..lineTo(x - b * .28, h)
          ..close(),
        p..color = const Color(0x0975ffff),
      );
    }
    for (int i = 0; i < 32; i++) {
      final x = (i * 83 + t * 8) % b;
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x, 6 + 4 * sin(i + t)),
          width: 18 + 12 * sin(i + t),
          height: 2,
        ),
        p..color = const Color(0x608ee7ef),
      );
      final y = h - ((t * 13 + 71 * i) % h);
      c.drawCircle(
        Offset(x + sin(i + t) * 4, y),
        1.2 + i % 4,
        p
          ..style = PaintingStyle.stroke
          ..color = const Color(0x60c4faff),
      );
      p.style = PaintingStyle.fill;
    }
    if (pond.visitor != null) reef.reef(c, s, t, night);
    for (int i = 0; i < (pond.visitor == null ? 42 : 18); i++) {
      final x = (i * 137.0) % b,
          a = h * (.08 + .28 * (1 + sin(i * 7)) / 2),
          sway = 10 * sin(i + t);
      c.drawPath(
        Path()
          ..moveTo(x - 5, h)
          ..quadraticBezierTo(x - 14, h - a * .7, x + sway, h - a)
          ..quadraticBezierTo(x - 2, h - a * .5, x + 5, h),
        p..color = i.isEven ? const Color(0xff176365) : const Color(0xff21817c),
      );
    }
    if (decor.contains('石景和新水草'))
      for (int i = 0; i < 12; i++) {
        c.drawOval(
          Rect.fromCenter(
            center: Offset(i * 73 % b, h),
            width: 50,
            height: 25 + 18 * sin(i),
          ),
          p..color = const Color(0xff30495d),
        );
      }
    if (decor.contains('荷叶水景'))
      for (int i = 0; i < 4; i++) {
        c.drawArc(
          Rect.fromCenter(
            center: Offset(b * .7 + i * 32, 10 + i * 3),
            width: 62,
            height: 16,
          ),
          .4,
          5.7,
          true,
          p..color = const Color(0xff498f71),
        );
      }
    if (decor.contains('雨夜窗景'))
      for (int i = 0; i < 65; i++) {
        final o = Offset(i * 53 % b, (i * 37 + t * 110) % h);
        c.drawLine(o, o + const Offset(-3, 10), p..color = Colors.white24);
      }
    if (decor.contains('发光水母群'))
      for (int i = 0; i < 3; i++) {
        final o = Offset(b * .7 + i * 19, h * .48 + sin(t + i) * 16);
        c.drawArc(
          Rect.fromCircle(center: o, radius: 10),
          pi,
          pi,
          true,
          p..color = const Color(0xaaca98fa),
        );
        for (int j = -1; j <= 1; j++) {
          c.drawLine(
            o + Offset(j * 4, 0),
            o + Offset(j * 4 + sin(t) * 3, 14),
            p,
          );
        }
      }
    for (int i = 0; i < pond.fish.length && i < 6; i++) {
      final f = w.school[i], m = pond.fish[i], a = t * 7 + f.phase;
      final size =
          min(1.45, s.shortestSide / 155) *
          (.7 + .3 * ((pond.ms - m * minute) / (5 * hour)).clamp(0, 1));
      c.save();
      c.translate(f.x * b, f.y * h);
      c.scale(
        size * (f.vx < 0 ? -1 : 1) * (.35 + .65 * min(1, f.vx.abs() * 18)),
        size,
      );
      c.rotate(f.vy * .9);
      final tail = sin(a) * 5;
      final color = fishColors[m]!;
      c.drawPath(
        Path()
          ..moveTo(-12, 0)
          ..quadraticBezierTo(-24, -3, -34, -14 + tail)
          ..quadraticBezierTo(-29, tail, -35, 14 + tail)
          ..close(),
        p..color = color,
      );
      c.drawPath(
        Path()
          ..moveTo(-12, -4)
          ..lineTo(-14, -16)
          ..quadraticBezierTo(4, -16, 8, -5)
          ..close(),
        p..color = Color.lerp(color, Colors.red, .28)!,
      );
      c.drawPath(
        Path()
          ..moveTo(-21, 0)
          ..cubicTo(-5, -19, 19, -16, 23, 0)
          ..cubicTo(18, 16, -4, 14, -21, 0),
        p..color = color,
      );
      c.drawArc(
        const Rect.fromLTWH(-12, -7, 32, 16),
        .35,
        2.6,
        false,
        p..color = const Color(0x88fff2c4),
      );
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-4, 4 + sin(a) * 2),
          width: 15,
          height: 6,
        ),
        p..color = Colors.white54,
      );
      if (m >= 600)
        for (int j = 0; j < 4; j++) {
          c.drawCircle(Offset(-10 + j * 5, -4 + sin(j) * 3), 2, p);
        }
      c.drawCircle(const Offset(13, -2), 4, p..color = Colors.white);
      c.drawCircle(
        const Offset(14, -2),
        2.8,
        p..color = const Color(0xff152536),
      );
      c.restore();
    }
    if (decor.contains('沉木拱桥'))
      c.drawArc(
        Rect.fromLTWH(b * .6, h - 43, 100, 80),
        pi,
        pi,
        false,
        p
          ..color = const Color(0xff996849)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10,
      );
    p
      ..style = PaintingStyle.fill
      ..strokeWidth = 1;
    if (decor.contains('纸莲灯')) {
      final o = Offset(b * .22, h * .8 + 3 * sin(t));
      c.drawCircle(
        o,
        29,
        p
          ..shader = const RadialGradient(
            colors: [Colors.amber, Colors.transparent],
          ).createShader(Rect.fromCircle(center: o, radius: 29)),
      );
      p.shader = null;
      for (int i = -2; i <= 2; i++) {
        c.drawOval(
          Rect.fromCenter(
            center: o + Offset(i * 7, 8 - i.abs() * 2),
            width: 10,
            height: 13,
          ),
          p..color = const Color(0xffff9a84),
        );
      }
    }
    if (pond.visitor case final int id) {
      final center = reef.position(s, t, id), radius = reef.radius(s);
      c.save();
      c.translate(center.dx, center.dy);
      if (cos(t * .44 + id) < 0) c.scale(-1, 1);
      c.translate(-radius, -radius);
      reef.VisitorArt(id, t).paint(c, Size.square(radius * 2));
      c.restore();
      if (pond.photo != null) {
        for (int j = 0; j < 4; j++) {
          c.drawArc(
            Rect.fromCircle(center: center, radius: radius),
            j * pi / 2 + .44,
            .7,
            false,
            p
              ..color = Colors.white70
              ..strokeWidth = 2
              ..style = PaintingStyle.stroke,
          );
        }
        p.style = PaintingStyle.fill;
      }
    }
    if (w.food != null) {
      final o = Offset(w.food!.dx * b, w.food!.dy * h), age = t - w.fed;
      for (int i = 0; i < 6; i++) {
        c.drawCircle(
          o + Offset(i * 5 - 12, age * 5 + sin(i) * 4),
          2,
          p..color = Colors.amber,
        );
      }
      if (age < 1)
        c.drawCircle(
          o,
          age * 36,
          p
            ..style = PaintingStyle.stroke
            ..color = Colors.white38,
        );
    }
  }
}
