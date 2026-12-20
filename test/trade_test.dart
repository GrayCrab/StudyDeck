import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:study_deck/games/cases/trade.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/backup.dart';
import 'package:study_deck/data/merge.dart';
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
  testWidgets('confirm five red items for one gold', (tester) async {
    final db = LibraryDb(NativeDatabase.memory());
    final l = Library(db, () => hour);
    await l.init();
    for (int i = 0; i < 5; i++) {
      await db.put(
        'game_events',
        Purchase(uid(), Kind.box, {}).event(l.device, 0, {
          'box': 1,
          'type': 9,
          'wear7': 2000000,
          'pattern': i,
        }),
      );
    }
    await l.refresh();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showDialog(context: c, builder: (_) => TradeDialog(l)),
              child: const Text('contract'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('contract'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('典藏'));
    await tester.pumpAndSettle();
    for (int i = 0; i < 5; i++) {
      final tile = find.byKey(ValueKey('ingredient-$i'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }
    expect(find.text('太阳王冠  100.00%'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ingredient-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('一键填充'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('无需时分'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(inventory(l.events).single['payload']['type'], 11);
    expect(l.wallet.spent, 600);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  test('wear boundaries and precision', () {
    expect(
      [
        0,
        699999,
        700000,
        1499999,
        1500000,
        3799999,
        3800000,
        4499999,
        4500000,
        scale,
      ].map(wear),
      [
        for (final label in conditions) ...[label, label],
      ],
    );
    expect(decimal(wearValue({'wear': 2345})), '0.2345000');
    expect(decimal(1234567), '0.1234567');
    final rng = Random(9281);
    final samples = List.generate(
      10000,
      (_) => wearValue(draw(1, rng.nextInt)),
    );
    expect(samples.every((n) => n >= 0 && n <= scale), isTrue);
    expect(
      samples.reduce((a, b) => a + b) / samples.length / scale,
      inInclusiveRange(.22, .24),
    );
    expect(
      samples.where((n) => n >= 4500000).length,
      inInclusiveRange(350, 700),
    );
  });
  for (int i = 0; i < 4; i++) {
    test('upgrade rank $i and reject reuse', () async {
      final db = LibraryDb(NativeDatabase.memory());
      addTearDown(db.close);
      final l = Library(db, () => hour);
      await l.init();
      final ids = <String>[];
      final n = i == 3 ? 5 : 10;
      for (int j = 0; j < n; j++) {
        final id = uid();
        ids.add(id);
        final p = {
          'type': offsets[i],
          'box': j % 2,
          'pattern': 123,
          'wear': j.isEven ? 1200 : 2400,
        };
        final e = Purchase(id, Kind.box, {}).event(l.device, 1, p)
          ..['version'] = 1
          ..['cost'] = 30;
        await db.put('game_events', e);
      }
      await l.refresh();
      final order = Purchase(uid(), Kind.trade, {'inputs': ids});
      await l.preference('locked', [ids.first]);
      await expectLater(l.buy(order), throwsStateError);
      expect(inventory(l.events).length, n);
      await l.preference('locked', <String>[]);
      await expectLater(
        l.buy(
          Purchase(uid(), Kind.trade, {'inputs': List.filled(n, ids.first)}),
        ),
        throwsFormatException,
      );
      await expectLater(
        l.buy(Purchase(uid(), Kind.trade, {'inputs': ids.skip(1).toList()})),
        throwsFormatException,
      );
      final e = await l.buy(order);
      expect(await l.buy(order), e);
      expect(l.wallet.spent, n * 30);
      expect(inventory(l.events).single, e);
      expect(quality(e['payload']['type']), i + 1);
      expect(wearValue(e['payload']), inInclusiveRange(700000, 2900000));
      await expectLater(
        l.buy(Purchase(uid(), Kind.trade, {'inputs': ids})),
        throwsFormatException,
      );
      final data = await snapshot(l);
      final pkg = unpack(pack(data, l.device, hour, {}));
      final b = Library(LibraryDb(NativeDatabase.memory()), () => hour);
      addTearDown(b.db.close);
      await b.init();
      for (int j = 0; j < 2; j++) {
        await commitPlan(b, await planImport(b, pkg, (_, _, _) async => true));
      }
      expect(b.wallet.spent, n * 30);
      expect(inventory(b.events).single, e);
      data['game_events']!.add({...e, 'id': uid()});
      expect(() => validate(data, hour), throwsFormatException);
    });
  }
}
