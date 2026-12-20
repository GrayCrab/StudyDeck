import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'common.dart';

class FirstSubject extends StatelessWidget {
  final VoidCallback add;
  const FirstSubject({required this.add, super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: CustomPaint(
      painter: NightLake(),
      child: Container(
        height: 284,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'S T U D Y   D E C K   /   0 1',
              style: TextStyle(
                color: blue,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '从第一分钟开始',
              style: TextStyle(
                fontSize: 25,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '为每门科目，留下一段学习轨迹。',
              style: TextStyle(color: Color(0xffd0deec), fontSize: 13),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: add,
              icon: const Icon(Icons.add),
              label: const Text('添加第一门科目'),
            ),
          ],
        ),
      ),
    ),
  );
}

class NightLake extends CustomPainter {
  @override
  bool shouldRepaint(NightLake old) => false;
  @override
  void paint(Canvas c, Size s) {
    final rect = Offset.zero & s, w = s.width, h = s.height, r = Random(743);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xff11223d),
          Color(0xff376b93),
          Color(0xffe8b298),
          Color(0xff203f58),
        ],
        stops: [0, .49, .73, 1],
      ).createShader(rect);
    c.drawRect(rect, paint);
    paint.shader = null;
    for (int i = 0; i < 100; i++) {
      c.drawCircle(
        Offset(w * r.nextDouble(), h * r.nextDouble() * .6),
        r.nextDouble() * 1.25,
        paint..color = Colors.white60,
      );
    }
    final moon = Offset(w * .79, h * .33);
    c.drawCircle(moon, 46, paint..color = const Color(0x22fff2df));
    c.drawCircle(moon, 34, paint..color = const Color(0xffffe1aa));
    for (int i = 0; i < 3; i++) {
      final path = Path()..moveTo(0, h);
      for (int j = 0; j <= 72; j++) {
        final x = j / 72;
        path.lineTo(
          x * w,
          h *
              (.51 +
                  i * .08 +
                  .07 * sin(x * 16 + i * 5) +
                  .05 * sin(x * 34) +
                  r.nextDouble() * .04),
        );
      }
      path.lineTo(w, h);
      c.drawPath(
        path..close(),
        paint
          ..color = [
            const Color(0xff516686),
            const Color(0xff294663),
            const Color(0xff112f47),
          ][i],
      );
    }
    c.drawRect(
      Rect.fromLTWH(0, .76 * h, w, h * .24),
      paint..color = const Color(0xff203c53),
    );
    for (int i = 0; i < 140; i++) {
      final x = r.nextDouble(), y = h * (.76 + r.nextDouble() * .24);
      c.drawLine(
        Offset(x * w, y),
        Offset(x * w + r.nextDouble() * 29, y),
        paint
          ..color = (x - .78).abs() < .04
              ? const Color(0x77ffc793)
              : const Color(0x3372b3d6),
      );
    }
    for (int i = 0; i < 20; i++) {
      final x = w * (.9 + r.nextDouble() * .12),
          y = h * (.77 + r.nextDouble() * .18);
      for (int j = 0; j < 4; j++) {
        final k = 5.0 + j * 3;
        c.drawPath(
          Path()
            ..moveTo(x - k, y - 32 + j * 13)
            ..lineTo(x, y - 68 + j * 12)
            ..lineTo(x + k, y - 32 + j * 13)
            ..close(),
          paint..color = const Color(0xff10273c),
        );
      }
    }
    c.drawRect(
      rect,
      paint
        ..shader = const LinearGradient(
          colors: [Color(0xff142237), Color(0xbf142237), Color(0x00142237)],
          stops: [0, .37, .89],
        ).createShader(rect),
    );
  }
}
