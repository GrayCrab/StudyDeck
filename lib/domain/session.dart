import 'dart:math';

import 'package:uuid/uuid.dart';

import 'time.dart';

String uid() => const Uuid().v4();
Json revision(Json row, [List<String>? parents]) => {
  ...row,
  'rev': uid(),
  'parents': parents ?? [if (row['rev'] != null) row['rev']],
  'deleted': row['deleted'] ?? false,
};
Json begin(String subject, String device, int at) => revision({
  'id': uid(),
  'device': device,
  'subject': subject,
  'state': 'running',
  'source': 'timer',
  'start': at,
  'note': '',
  'parts': [
    {'id': uid(), 'start': at, 'end': null},
  ],
});
Json transition(Json s, String action, int at, {bool suspect = false}) {
  final state = s['state'];
  if (state == 'done' || state == action) return s;
  final parts = [for (final p in s['parts']) Json.from(p)];
  final int floor = parts.isEmpty
      ? s['start']
      : parts.last['end'] ?? parts.last['start'];
  final t = max(at, floor);
  if (state == 'running') {
    if (t == parts.last['start']) {
      parts.removeLast();
    } else {
      parts.last['end'] = t;
    }
  } else if (action == 'running') {
    parts.add({'id': uid(), 'start': t, 'end': null});
  }
  return revision({
    ...s,
    'state': action,
    'parts': parts,
    'rawAt': at,
    'suspect': suspect || at < floor || s['suspect'] == true,
    if (action == 'done') 'end': t,
  });
}
