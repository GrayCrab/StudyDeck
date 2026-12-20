import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../domain/time.dart';
import 'catalog.dart';

const colors = [
  Color(0xff65b9ff),
  Color(0xffaf93ff),
  Color(0xffea84c0),
  Color(0xffff665d),
  Color(0xffffcd62),
];

class Relic extends CustomPainter {
  final Json p;
  Relic(this.p);
  @override
  bool shouldRepaint(Relic old) => p != old.p;
  @override
  void paint(Canvas c, Size s) {
    final int type = p['type'], box = p['box'], pattern = p['pattern'];
    final shade = colors[quality(type)],
        base = [
          const Color(0xff35bab6),
          const Color(0xfff48a41),
          const Color(0xff9684ed),
        ][box];
    final r = s.shortestSide * .42;
    c.translate(s.width / 2, s.height / 2);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.white, base, shade, const Color(0xff172b49)],
        stops: const [0, .32, .72, 1],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    final path = Path();
    final sides = [4, 6, 3, 5, 7, 8, 6, 3, 10, 12, 5, 8][type];
    for (int i = 0; i < sides * 2; i++) {
      final a = i * pi / sides - pi / 2;
      final len = r * (i.isEven ? 1 : .42 + .13 * (type % 4));
      final x = cos(a) * len * (box == 0 ? .78 : 1),
          y = sin(a) * len * (box == 2 ? .74 : 1);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    c.drawShadow(path, shade, 6, false);
    c.drawPath(path, paint);
    paint
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = Colors.white70;
    c.drawPath(path, paint);
    c.save();
    c.clipPath(path);
    c.rotate(pattern * pi / 500);
    for (int i = 0; i < 3 + type; i++) {
      c.drawLine(
        Offset(-r, r * (i / 7 - .7)),
        Offset(r, r * (i / 7 - .2)),
        paint..color = Colors.white24,
      );
    }
    final rand = Random(pattern);
    for (int i = 0; i < wearValue(p) / 230000; i++) {
      final o = Offset(
        rand.nextDouble() * r * 2 - r,
        rand.nextDouble() * r * 2 - r,
      );
      c.drawLine(
        o,
        o + Offset(r * .22, r * .13),
        paint..color = Colors.black38,
      );
    }
    c.restore();
    c.drawCircle(
      Offset.zero,
      r * .33,
      paint
        ..style = PaintingStyle.fill
        ..color = const Color(0xff122336),
    );
    paint
      ..style = PaintingStyle.stroke
      ..color = shade
      ..strokeWidth = 2;
    c.drawCircle(Offset.zero, r * .32, paint);
    for (int j = 0; j < type % 6 + 2; j++) {
      c.rotate(pi * 2 / (type % 6 + 2));
      c.drawLine(Offset(0, r * .07), Offset(r * .09, r * .24), paint);
    }
  }
}

Widget tile(Json p) => Container(
  width: 104,
  height: 118,
  margin: const EdgeInsets.all(3),
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        colors[quality(p['type'])].withValues(alpha: .35),
        const Color(0xff202f43),
      ],
    ),
    border: Border(
      bottom: BorderSide(width: 3, color: colors[quality(p['type'])]),
    ),
  ),
  child: Column(
    children: [
      Expanded(
        child: CustomPaint(size: const Size(96, 86), painter: Relic(p)),
      ),
      Text(itemName(p), style: const TextStyle(fontSize: 13)),
      const SizedBox(height: 5),
    ],
  ),
);

class Reel extends StatefulWidget {
  final Json p;
  final bool mute;
  const Reel(this.p, this.mute, {super.key});
  @override
  State<Reel> createState() => _ReelState();
}

class _ReelState extends State<Reel> with SingleTickerProviderStateMixin {
  late final AnimationController a;
  late final cards = List.generate(
    48,
    (i) => i == 39 ? widget.p : draw(widget.p['box']),
  );
  @override
  void initState() {
    super.initState();
    a = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );
    a.forward().whenComplete(() {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  double travel(double t) {
    const length = .15 + 1 + 2.5 / 3;
    if (t < .3) return t * t / .6 / length;
    if (t < 1.3) return (t - .15) / length;
    return 1 - 2.5 / 3 * pow((3.8 - t) / 2.5, 3) / length;
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(8),
    backgroundColor: const Color(0xff101925),
    constraints: const BoxConstraints(maxWidth: 970),
    child: SizedBox(
      height: 260,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              '星轨补给站    /    ${boxes[widget.p['box']]}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                letterSpacing: 2,
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (c, b) => AnimatedBuilder(
                animation: a,
                builder: (c, child) {
                  final x = 3 + 36 * travel(a.value * 3.8);
                  return ClipRect(
                    child: Stack(
                      children: [
                        for (int i = 0; i < 48; i++)
                          if ((i - x).abs() * 110 < b.maxWidth / 2 + 110)
                            Positioned(
                              left: b.maxWidth / 2 - 55 + (i - x) * 110,
                              top: (b.maxHeight - 124) / 2,
                              child: tile(cards[i]),
                            ),
                        const Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xff101925),
                                  Colors.transparent,
                                  Colors.transparent,
                                  Color(0xff101925),
                                ],
                                stops: [0, .2, .8, 1],
                              ),
                            ),
                          ),
                        ),
                        const Align(
                          alignment: Alignment.topCenter,
                          child: Icon(
                            Icons.arrow_drop_down,
                            color: Colors.amber,
                            size: 32,
                          ),
                        ),
                        const Align(
                          alignment: Alignment.bottomCenter,
                          child: Icon(
                            Icons.arrow_drop_up,
                            color: Colors.amber,
                            size: 32,
                          ),
                        ),
                        const Center(
                          child: VerticalDivider(
                            width: 2,
                            thickness: 2,
                            color: Colors.amber,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              a.stop();
              Navigator.pop(context);
            },
            child: const Text('跳过'),
          ),
        ],
      ),
    ),
  );
}
