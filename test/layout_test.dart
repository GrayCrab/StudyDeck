import 'dart:math';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:study_deck/features/focus_mode.dart';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/features/home.dart';
import 'package:study_deck/games/aquarium/pond.dart';
import 'package:study_deck/main.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  test('pond bounds', () {
    final f = Fish(Random(3));
    for (int i = 0; i < 10000; i++) {
      f.move(i / 30, 1 / 30, i % 600 < 100 ? Offset.zero : null);
      expect(f.x, inInclusiveRange(.13, .87));
      expect(f.y, inInclusiveRange(.16, .8));
    }
  });
  for (final size in [const Size(360, 800), const Size(1280, 720)]) {
    testWidgets('library $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final clock = StudyClock();
      final l = Library(LibraryDb(NativeDatabase.memory()), clock.read);
      await l.init();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [libraryProvider.overrideWithValue(l)],
          child: StudyDeck(clock),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('添加第一门科目'), findsOneWidget);
      await l.saveSubject({'name': '数学' * 20});
      await tester.pumpAndSettle();
      expect(find.text('开始学习'), findsOneWidget);
      await tester.ensureVisible(find.text('开始学习'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('开始学习'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      if (Platform.isWindows) {
        expect(find.byType(FocusMode), findsOneWidget);
        if (size.width >= 840) {
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          await tester.pump();
        } else {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();
          expect(l.running, isTrue);
        }
      }
      final inFocus = Platform.isWindows && size.width >= 840;
      if (!inFocus) expect(find.byType(Pond), findsOneWidget);
      await tester.tap(find.text(inFocus ? '结束学习' : '结束'));
      await tester.pump();
      expect(l.active, isNull);
      await tester.pump(const Duration(milliseconds: 400));
      final summary = find.textContaining('本次 +');
      expect(summary, findsOneWidget);
      final context = tester.element(summary);
      expect(DefaultTextStyle.of(context).style.color, const Color(0xffe5eff9));
      expect(
        context.findAncestorWidgetOfExactType<Material>()?.color,
        const Color(0xff1b2838),
      );
      await tester.pumpWidget(const SizedBox());
      await l.db.close();
    });
  }
}
