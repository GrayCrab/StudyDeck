import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/domain/oj.dart';
import 'package:study_deck/features/profile.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  test('ACM level thresholds and remaining problems', () {
    expect([0, 49, 50, 943, 950].map(acLevel), [1, 1, 2, 19, 20]);
    expect(nextAc(943), 7);
    expect(nextAc(950), 50);
  });
  Map submission(int i, int platform, String verdict) => {
    'id': '$i',
    'account': 'a',
    'platform': platform,
    'problemKey': 'P1',
    'title': '题目$i',
    'time': '2026-03-0${i}T12:00:00+08:00',
    'verdict': verdict,
  };
  final example = jsonEncode({
    'accounts': {'Codeforces': 'A'},
    'submissions': [
      submission(1, 0, 'WRONG_ANSWER'),
      submission(2, 0, 'OK'),
      submission(2, 0, 'OK'),
      submission(3, 0, 'OK'),
      submission(3, 3, 'AC'),
      submission(4, 2, '答案正确'),
      submission(5, 1, 'AC'),
      submission(6, 0, 'OK')..['account'] = 'other',
    ],
    'luoguPassedProblems': {
      'account': 'a',
      'problems': [
        {'key': 'P1', 'title': '例题'},
      ],
    },
  });
  final data = Training.parse(example);
  test('unique per platform, keep first AC and undated Luogu', () {
    expect(data.solved.length, 5);
    expect(data.attempts.length, 6);
    expect(data.solved.firstWhere((r) => r.platform == 0).title, '题目2');
    expect(data.attempts.last.result, 'WA');
    expect(data.solved.last.ms, isNull);
    expect(() => Training.parse('{}'), throwsFormatException);
  });
  testWidgets('ACM wall selection, date drilldown, retain successful sync', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = LibraryDb(NativeDatabase.memory());
    addTearDown(db.close);
    final l = Library(
      db,
      () => DateTime.utc(2026, 3, 5, 6).millisecondsSinceEpoch,
    );
    await l.init();
    await l.preference('ojSource', 'sample');
    int calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(
            l,
            readSource: (_) async {
              if (calls++ > 0) throw const FormatException();
              return data;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('ACM 提交墙'));
    await tester.pumpAndSettle();
    expect(find.text('全部提交'), findsOneWidget);
    await tester.tap(find.text('总 AC'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('2026-03-02')));
    await tester.pumpAndSettle();
    expect(find.text('题目2'), findsOneWidget);
    expect(find.text('题目3'), findsNothing);
    await tester.tap(find.text('同步本地记录'));
    await tester.pumpAndSettle();
    expect(find.textContaining('上次成功'), findsOneWidget);
    expect(find.text('题目2'), findsOneWidget);
    expect(l.events, isEmpty);
  });
}
