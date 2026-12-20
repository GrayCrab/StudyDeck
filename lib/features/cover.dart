import 'dart:io';
import 'subject_art.dart';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../data/library.dart';
import '../domain/time.dart';

Future<Directory> covers() async => Directory(
  '${(await getApplicationSupportDirectory()).path}/covers',
).create(recursive: true);
Uint8List reduce(Uint8List bytes) {
  final source = img.decodeImage(bytes);
  if (source == null) throw StateError('无法识别图片');
  return img.encodeJpg(
    img.copyResize(img.bakeOrientation(source), width: min(440, source.width)),
    quality: 88,
  );
}

Future<String?> choose() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
  );
  if (result == null) return null;
  final file = File(result.files.single.path!);
  if (await file.length() > 10 * 1024 * 1024) throw StateError('图片不能超过 10 MB');
  final data = await file.readAsBytes(), dir = await covers();
  final key = sha256.convert(data).toString();
  final thumb = await compute(reduce, data);
  await File('${dir.path}/$key.thumb').writeAsBytes(thumb);
  await File('${dir.path}/$key').writeAsBytes(data);
  return key;
}

class Cover extends StatefulWidget {
  final Json row;
  final bool wide;
  const Cover(this.row, {super.key, this.wide = false});
  @override
  State<Cover> createState() => _CoverState();
}

class _CoverState extends State<Cover> {
  late final directory = covers();
  @override
  Widget build(BuildContext context) {
    final s = widget.row;
    final key = widget.wide ? s['background'] ?? s['cover'] : s['cover'];
    final fallback = Platform.isWindows
        ? RepaintBoundary(
            child: CustomPaint(painter: SubjectArt(s['name'], widget.wide)),
          )
        : CustomPaint(
            painter: Landscape(
              (s['name'] as String).runes.fold(
                1,
                (h, r) => (31 * h + r) % 65536,
              ),
            ),
            child: Center(
              child: Text(
                (s['name'] as String).characters.take(2).toString(),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                ),
              ),
            ),
          );
    if (key == null) return fallback;
    return FutureBuilder(
      future: directory,
      builder: (context, d) => d.hasData
          ? Image.file(
              File('${d.data!.path}/$key${widget.wide ? '' : '.thumb'}'),
              fit: BoxFit.cover,
              alignment: Alignment(0, (s['crop'] ?? 0).toDouble()),
              errorBuilder: (_, _, _) => fallback,
            )
          : fallback,
    );
  }
}

class Landscape extends CustomPainter {
  final int seed;
  Landscape(this.seed);
  @override
  void paint(Canvas c, Size s) {
    final rand = Random(seed), h = (seed % 360).toDouble();
    Color tone(double v) => HSVColor.fromAHSV(1, h, .55, v).toColor();
    final rect = Offset.zero & s;
    c.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tone(.34), tone(.94), const Color(0xffffbf87)],
        ).createShader(rect),
    );
    final p = Paint()..color = const Color(0x99fff6cd);
    for (int i = 0; i < 38; i++) {
      c.drawCircle(
        Offset(rand.nextDouble() * s.width, rand.nextDouble() * s.height * .56),
        rand.nextDouble() * 1.4,
        p,
      );
    }
    c.drawCircle(
      Offset(s.width * (.22 + rand.nextDouble() * .56), s.height * .32),
      s.shortestSide * .19,
      p,
    );
    for (int layer = 0; layer < 4; layer++) {
      final path = Path()..moveTo(0, s.height);
      for (int j = 0; j <= 14; j++) {
        path.lineTo(
          s.width * j / 14,
          s.height *
              (.58 +
                  .105 * layer +
                  .09 * sin(j * .55 + layer) +
                  rand.nextDouble() * .1),
        );
      }
      path.lineTo(s.width, s.height);
      c.drawPath(path..close(), p..color = tone(.57 - .125 * layer));
    }
  }

  @override
  bool shouldRepaint(Landscape old) => old.seed != seed;
}

Future<void> subjectEditor(BuildContext context, Library l, [Json? old]) async {
  final name = TextEditingController(text: old?['name']),
      intro = TextEditingController(text: old?['intro']);
  final s = <String, dynamic>{...?old};
  String? error;
  bool busy = false;
  await showDialog<void>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        insetPadding: const EdgeInsets.all(16),
        title: Text(old == null ? '添加科目' : '编辑科目'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  autofocus: true,
                  maxLength: 40,
                  onChanged: (_) => set(() {}),
                  decoration: const InputDecoration(labelText: '科目名称'),
                ),
                TextField(
                  controller: intro,
                  maxLines: 3,
                  maxLength: 300,
                  decoration: const InputDecoration(labelText: '简介'),
                ),
                Row(
                  children: [
                    SizedBox(
                      height: 126,
                      width: 84,
                      child: Cover({...s, 'name': name.text}),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          for (final key in ['cover', 'background'])
                            TextButton.icon(
                              icon: const Icon(Icons.image_outlined),
                              label: Text(key == 'cover' ? '选择封面' : '选择背景'),
                              onPressed: () async {
                                try {
                                  final value = await choose();
                                  if (value != null && c.mounted)
                                    set(() => s[key] = value);
                                } catch (e) {
                                  if (c.mounted) set(() => error = '$e');
                                }
                              },
                            ),
                          if (s['cover'] != null)
                            Slider(
                              min: -1,
                              value: (s['crop'] ?? 0).toDouble(),
                              onChanged: (v) => set(() => s['crop'] = v),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (Platform.isWindows) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 96,
                    width: double.infinity,
                    child: Cover({...s, 'name': name.text}, wide: true),
                  ),
                  Wrap(
                    children: [
                      for (final key in ['cover', 'background'])
                        if (s[key] != null)
                          TextButton(
                            onPressed: () => set(() {
                              s[key] = null;
                              s['crop'] = 0.0;
                            }),
                            child: Text(key == 'cover' ? '恢复默认封面' : '恢复默认背景'),
                          ),
                    ],
                  ),
                ],
                if (error != null)
                  Text(error!, style: const TextStyle(color: Colors.orange)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    set(() => busy = true);
                    try {
                      await l.saveSubject({
                        ...s,
                        'name': name.text,
                        'intro': intro.text,
                      });
                      if (c.mounted) Navigator.pop(c);
                    } catch (e) {
                      if (c.mounted)
                        set(() {
                          error = '$e';
                          busy = false;
                        });
                    }
                  },
            child: const Text('保存'),
          ),
        ],
      ),
    ),
  );
}
