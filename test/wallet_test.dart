import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/data/store.dart';
import 'package:study_deck/domain/session.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/domain/wallet.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  final lamp = Purchase(uid(), Kind.decor, {'item': '纸莲灯'});
  Json adventure(int n) =>
      Purchase(uid(), Kind.expedition, {'minutes': n}).event('a', 0, {});
  test('T21 remainder, pending excluded', () async {
    int time = hour;
    final l = Library(LibraryDb(NativeDatabase.memory()), () => time);
    addTearDown(l.db.close);
    await l.init();
    await l.saveSubject({'name': 'A'});
    for (final s in [35, 25, 300]) {
      await l.timer('running', id: l.subjects.first['id']);
      time += s * 1000;
      await l.timer(s == 300 ? 'paused' : 'done');
    }
    expect(l.wallet.balance, 1);
  });
  test('T22 spend independent of time', () {
    final w = Wallet(210 * minute, [
      lamp.event('a', 0, lamp.params),
      adventure(60),
      Purchase(uid(), Kind.box, {}).event('a', 0, {}),
    ]);
    expect(w.balance, 10);
    expect(w.earned, 210);
  });
  test('T23 offline debt', () {
    final events = [adventure(40), adventure(50)];
    expect(Wallet(hour, events).debt, 30);
    expect(Wallet(hour, events).balance, 0);
    expect(Wallet(105 * minute, events).balance, 15);
  });
  test('T24 business id dedup', () {
    final a = lamp.event('a', 0, lamp.params),
        b = Purchase(uid(), Kind.decor, lamp.params).event('b', 1, lamp.params);
    expect(Wallet(hour, [a, b, a, b]).spent, 20);
  });
  test('duplicate operation in transaction', () async {
    final l = Library(LibraryDb(NativeDatabase.memory()), () => hour);
    addTearDown(l.db.close);
    await l.init();
    await l.saveSubject({'name': 'A'});
    await l.edit({
      'subject': l.subjects.first['id'],
      'parts': [
        {'id': uid(), 'start': 0, 'end': hour},
      ],
    });
    await Future.wait([l.buy(lamp), l.buy(lamp)]);
    expect(l.wallet.spent, 20);
    expect(l.events, hasLength(1));
  });
}
