import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/library.dart';
import '../domain/time.dart';

const blue = Color(0xff66c0f4),
    green = Color(0xff83dea6),
    gold = Color(0xffffce80),
    panel = Color(0xff1b2838),
    muted = Color(0xffa1b4c9);
const digits = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
  fontWeight: FontWeight.w600,
);
String stamp(Library l, int? ms, {bool dateOnly = false}) {
  if (ms == null) return '尚未学习';
  final d = tz.TZDateTime.fromMillisecondsSinceEpoch(l.zone, ms);
  return d.toString().substring(0, dateOnly ? 10 : 19);
}

void message(BuildContext c, Object e) {
  if (c.mounted)
    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$e')));
}

Future<bool> attempt(BuildContext c, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (c.mounted) message(c, e);
    return false;
  }
}

Future<bool> confirm(BuildContext c, String title, String body) =>
    showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('确认'),
          ),
        ],
      ),
    ).then((v) => v ?? false);
Widget section(String s) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 16),
  child: Text(
    s,
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
  ),
);
Widget metric(BuildContext c, String label, int ms) => InkWell(
  onTap: () => message(c, '$label  ${clock(ms)}'),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: muted)),
      Text(duration(ms), style: digits.copyWith(fontSize: 20)),
    ],
  ),
);
Future<int?> pickTime(BuildContext context, Library l, int value) async {
  final local = tz.TZDateTime.fromMillisecondsSinceEpoch(l.zone, value);
  final date = await showDatePicker(
    context: context,
    initialDate: local,
    firstDate: DateTime(1900),
    lastDate: DateTime(2200),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(local),
  );
  return time == null
      ? null
      : tz.TZDateTime(
          l.zone,
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ).millisecondsSinceEpoch;
}
