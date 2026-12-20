import 'dart:io';
import 'package:timezone/data/latest.dart' as tz;

import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/domain/time.dart';

void main() {
  tz.initializeTimeZones();
  test('T02 reopen durable SQLite database', () async {
    final tmp = await Directory.systemTemp.createTemp('studydeck_');
    final file = File('${tmp.path}/test.sqlite');
    int t = hour;
    Future<Library> open() async {
      final l = Library(LibraryDb.open(file), () => t);
      await l.init();
      return l;
    }

    var l = await open();
    await l.saveSubject({'name': '数学'});
    await l.timer('running', id: l.subjects.single['id']);
    t += 10 * minute;
    await l.db.close();
    t += 20 * minute;
    l = await open();
    expect(l.elapsed(t), 30 * minute);
    await l.timer('paused');
    await l.db.close();
    t += minute;
    l = await open();
    expect(l.elapsed(t), 30 * minute);
    await l.timer('done');
    expect(l.saved.total, 30 * minute);
    await l.db.close();
    await tmp.delete(recursive: true);
  });
}
