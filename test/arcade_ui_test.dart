import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/features/home.dart';
import 'package:study_deck/games/cases/art.dart';
import 'package:study_deck/games/cases/catalog.dart';
import 'package:study_deck/games/expedition/battle.dart';
import 'package:study_deck/main.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  testWidgets('Reel skip and resize', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showDialog(context: c, builder: (_) => Reel(draw(2), true)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    tester.view.physicalSize = const Size(480, 820);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pump();
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });
  testWidgets('arcade, camp, box previews at 360px', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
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
    await tester.tap(find.text('游戏厅'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byType(Battle), findsOneWidget);
    for (final text in ['营地 · 0 波 · 0 铁屑', '箱架 · 0 件藏品']) {
      final item = find.text(text);
      await tester.ensureVisible(item);
      await tester.pump();
      await tester.tap(item);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pumpWidget(const SizedBox());
    await l.db.close();
  });
}
