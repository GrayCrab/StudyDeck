import 'package:study_deck/data/season_style.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/features/focus_mode.dart';
import 'package:study_deck/features/home.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  testWidgets('focus intro, pause, leave, resume and finish a single session', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const preview = bool.fromEnvironment('PREVIEW');
    if (preview)
      await tester.runAsync(() async {
        final font = FontLoader('Yahei')
          ..addFont(
            File(
              'C:/Windows/Fonts/msyh.ttc',
            ).readAsBytes().then(ByteData.sublistView),
          );
        await font.load();
        final icons = FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
        await icons.load();
      });
    final key = GlobalKey();
    Future<void> capture(String name) async {
      if (!preview) return;
      await tester.runAsync(() async {
        final img =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        await File('build/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
        img.dispose();
      });
    }

    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(fullScreenChannel, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(fullScreenChannel, null),
    );
    int now = 100000000;
    final l = Library(LibraryDb(NativeDatabase.memory()), () => now);
    await l.init();
    await l.preference('xp.${l.currentSeason}', 700);
    await l.equip(SeasonStyle(l.currentSeason, 7));
    await l.saveSubject({'name': '算法竞赛'});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [libraryProvider.overrideWithValue(l)],
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData.dark().copyWith(
              textTheme: ThemeData.dark().textTheme.apply(
                fontFamily: preview ? 'Yahei' : null,
              ),
            ),
            home: Home(StudyClock()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('开始学习'));
    await tester.pump();
    await tester.pump();
    expect(calls, ['enter']);
    expect(find.text('StudyDeck'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1300));
    expect(find.text('StudyDeck'), findsOneWidget);
    await capture('StudyDeck-logo');
    now += 3000;
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:00:03'), findsOneWidget);
    now += 25 * minute + 15000;
    await tester.pump(const Duration(seconds: 1));
    await capture('StudyDeck-focus');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(l.running, false);
    now += minute;
    await tester.tap(find.text('继续'));
    await tester.pump();
    expect(l.running, true);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(l.running, true);
    await tester.tap(find.byTooltip('进入专注模式'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('结束学习'));
    await tester.pump();
    await tester.pump();
    expect(l.sessions.length, 1);
    expect(l.saved.total, 25 * minute + 18000);
    expect(calls, ['enter', 'leave', 'enter', 'leave']);
    await tester.pumpWidget(const SizedBox());
    await l.db.close();
  }, skip: !Platform.isWindows);
}
