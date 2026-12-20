import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/data/store.dart';
import 'package:study_deck/domain/session.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/domain/wallet.dart';
import 'package:study_deck/games/cases/catalog.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  test('T27 exact odds', () {
    expect(
      [0, 8080, 8081, 9614, 9615, 9914, 9915, 9974, 9975, 9999].map(grade),
      [0, 0, 1, 1, 2, 2, 3, 3, 4, 4],
    );
    for (final pool in names) {
      expect(pool.toSet().length, 12);
    }
    final f = List.filled(5, 0);
    for (int i = 0; i < 10000; i++) {
      int j = 0;
      final p = draw(0, (n) => j++ == 0 ? i : n - 1);
      f[quality(p['type'])]++;
    }
    expect(f, [8081, 1534, 300, 60, 25]);
  });
  test('T25 T26 committed instance survives reload', () async {
    final db = LibraryDb(NativeDatabase.memory());
    addTearDown(db.close);
    final l = Library(db, () => 2 * hour);
    await l.init();
    await l.saveSubject({'name': 'A'});
    await l.edit({
      'subject': l.subjects.first['id'],
      'parts': [
        {'id': uid(), 'start': 0, 'end': 120 * minute},
      ],
    });
    final order = Purchase(uid(), Kind.box, {'box': 1});
    final first = l.buy(order);
    await expectLater(
      l.buy(Purchase(uid(), Kind.box, {'box': 0})),
      throwsStateError,
    );
    final result = await first;
    final reload = Library(db, () => 2 * hour);
    await reload.init();
    expect(await reload.buy(order), result);
    expect(reload.events, hasLength(1));
    expect(reload.wallet.balance, 0);
  });
}
