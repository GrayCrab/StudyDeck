import 'package:study_deck/data/season_style.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/data/database.dart';
import 'package:study_deck/data/library.dart';
import 'package:study_deck/domain/session.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/features/home.dart';
import 'package:study_deck/games/aquarium/pond.dart';
import 'package:study_deck/games/aquarium/visitors.dart' as fauna;
import 'package:study_deck/games/journey.dart';
import 'package:study_deck/games/expedition/battle.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  for (final w in [1280, 840]) {
    testWidgets('Windows library and mode switch $w', (tester) async {
      tester.view.physicalSize = Size(w.toDouble(), 800);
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
      final clock = StudyClock(),
          l = Library(
            LibraryDb(NativeDatabase.memory()),
            () => DateTime.utc(2026, 12, 18, 12).millisecondsSinceEpoch,
          );
      await l.init();
      for (final name in [
        '算法竞赛',
        '高等数学',
        '英语阅读',
        '线性代数',
        '计算机网络',
        '操作系统',
        '数据结构',
        '大学物理',
      ]) {
        await l.saveSubject({
          'name': name,
          'favorite': ['算法竞赛', '高等数学'].contains(name),
        });
      }
      final id = l.subjects.first['id'];
      for (int i = 0; i < 5; i++) {
        final end = l.now() - i * 24 * hour;
        await l.edit({
          'subject': id,
          'parts': [
            {'id': uid(), 'start': end - (90 + i * 12) * minute, 'end': end},
          ],
          'note': ['动态规划 · 区间 DP', '图论 · 最短路径', '二分与贪心', '树状数组', '模拟赛复盘'][i],
        });
      }
      final key = GlobalKey();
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
              home: Home(clock),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> capture(String name) async {
        if (!preview || w != 1280) return;
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/arcade-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture('library');
      await tester.tap(
        w == 840 ? find.byTooltip('任务与通行证 · 4 项可领') : find.text('学习通行证'),
      );
      await tester.pumpAndSettle();
      expect(find.text('每日任务'), findsOneWidget);
      await capture('missions');
      await tester.tap(find.text('行星轨道'));
      await tester.pumpAndSettle();
      expect(find.text('未解锁'), findsOneWidget);
      await capture('wardrobe');
      await tester.tap(find.byType(CloseButton).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('领取 +20').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('已领取  +20'), findsOneWidget);
      await tester.tap(find.text('每周挑战'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('轻松'));
      await tester.pumpAndSettle();
      expect(l.prefs['difficulty.week'], 0);
      await tester.tap(find.byType(CloseButton).last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('收藏夹'));
      await tester.pump();
      expect(find.text('算法竞赛'), findsNWidgets(2));
      await tester.tap(find.textContaining('收藏夹'));
      await tester.pump();
      expect(find.text('算法竞赛'), findsNWidgets(3));
      await tester.tap(find.text('算法竞赛').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(find.text('学习动态'), findsOneWidget);
      expect(find.text('科目熟练度'), findsOneWidget);
      await tester.tap(find.text('学习资源 · 0'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      await tester.tap(find.text('网址'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      await tester.enterText(
        find.byType(TextField).last,
        'https://example.com/course',
      );
      await tester.tap(find.text('添加'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(find.text('https://example.com/course'), findsOneWidget);
      expect(
        tester.widget<Checkbox>(find.byType(Checkbox).last).value,
        isFalse,
      );
      await tester.tap(find.byType(Checkbox).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      await tester.tap(find.text('完成'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(find.text('学习资源 · 1'), findsOneWidget);
      expect(l.prefs['resources.$id'].single['auto'], true);
      if (preview && w == 1280) {
        await tester.runAsync(() async {
          final img =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/StudyDeck-preview.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          img.dispose();
        });
      }
      await tester.tap(find.text('游戏厅').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('进入补给站'), findsOneWidget);
      await capture('home');
      await tester.tap(find.text('个人主页').first);
      await tester.pumpAndSettle();
      await l.preference('xp.${l.currentSeason}', 1000);
      await l.equip(SeasonStyle(l.currentSeason, 9));
      await l.equip(SeasonStyle(l.currentSeason, 8));
      await l.preference('eco', true);
      await tester.tap(
        w == 840
            ? find.byTooltip('任务与通行证 · 3 项可领')
            : find.textContaining('任务 · ').first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('星轨之翼'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('装备'));
      await tester.pumpAndSettle();
      expect(l.equipped(Slot.frame)?.tier, 10);
      await tester.tap(find.byType(CloseButton).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton).last);
      await tester.pumpAndSettle();
      expect(find.text('学习记录墙'), findsOneWidget);
      await capture('profile');
      await l.equip(SeasonStyle(l.currentSeason, 10), reset: true);
      await l.preference('eco', false);
      await tester.tap(find.byTooltip('调整导航顺序'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('上移ACM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存顺序'));
      await tester.pumpAndSettle();
      expect(l.prefs['navOrder'].first, 5);
      expect(
        tester.getTopLeft(find.text('ACM')).dx,
        lessThan(tester.getTopLeft(find.text('学习库').first).dx),
      );
      const sample = String.fromEnvironment('TRAINING_FIXTURE');
      if (sample.isNotEmpty) await l.preference('ojSource', sample);
      await tester.tap(find.text('ACM'));
      await tester.pump();
      if (sample.isNotEmpty) {
        for (int i = 0; i < 40 && l.prefs['acmSolved'] == null; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 850));
        expect(l.prefs['acmSolved'], isNotNull);
        await capture('acm');
      }
      expect(find.text('同步本地记录'), findsOneWidget);
      await tester.tap(find.byTooltip('返回个人主页'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('记录次数'));
      await tester.pumpAndSettle();
      final dateCell = find.byKey(const ValueKey('2026-12-18'));
      await tester.ensureVisible(dateCell);
      await tester.pumpAndSettle();
      await tester.tap(dateCell);
      await tester.pumpAndSettle();
      expect(find.textContaining('1 条'), findsOneWidget);
      await tester.tap(find.text('游戏厅').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      Future<void> click(String text) async {
        await tester.tap(find.text(text).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      await click('窗边鱼塘');
      await click('开启抓拍');
      final surface = find.byType(Pond).first;
      final tank =
          tester
                  .widgetList<CustomPaint>(
                    find.descendant(
                      of: surface,
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .firstWhere((p) => p.painter is Tank)
                  .painter
              as Tank;
      await tester.tapAt(
        tester.getTopLeft(surface) +
            fauna.position(tester.getSize(surface), tank.w.t, l.visitor),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(l.stars(l.visitor), 3);
      await capture('pond');
      await click('余烬远征');
      expect(find.textContaining('经验 +150'), findsOneWidget);
      await click('5 分');
      expect(find.textContaining('经验 +60'), findsOneWidget);
      await click('10 分');
      await click('出发  ·  10 时分');
      await click('取消');
      expect(l.events, isEmpty);
      await capture('camp');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await click('免费试演 10 秒');
      await tester.pump(const Duration(milliseconds: 1890));
      await tester.pump();
      final fight =
          tester
                  .widgetList<CustomPaint>(
                    find.descendant(
                      of: find.byType(Battle),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .firstWhere((p) => p.painter is BattleArt)
                  .painter
              as BattleArt;
      expect(fight.timer.value, greaterThan(2));
      await capture('combat');
      await click('结束试演');
      await click('免费冲刺');
      await click('晨雾林道');
      await click('挑战布局 #22');
      await click('开始冲刺');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      for (int step = 0; step < 14; step++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      await capture('sprint');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.text('已暂停'), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(l.events, isEmpty);
      await click('游戏主页');
      await tester.tap(find.text('进入补给站'));
      await tester.pumpAndSettle();
      await capture('station');
      await tester.tap(find.textContaining('免费开启 ·'));
      await tester.pumpAndSettle();
      expect(find.textContaining('不扣时分'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(l.events, isEmpty);
      expect(find.textContaining('开启雾港箱'), findsOneWidget);
      await tester.tap(find.text('赤砂箱'));
      await tester.pumpAndSettle();
      expect(find.textContaining('开启赤砂箱'), findsOneWidget);
      await tester.tap(find.text('我的库存'));
      await tester.pumpAndSettle();
      expect(find.text('没有符合条件的藏品'), findsOneWidget);
      await l.preference('mute', true);
      await tester.tap(find.text('星轨补给站'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('开启赤砂箱'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('跳过'));
      await tester.pumpAndSettle();
      expect(find.textContaining('新获得'), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('我的库存'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(GridView),
              matching: find.byType(InkWell),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('锁定'));
      await tester.pumpAndSettle();
      expect(l.prefs['locked'], contains(l.events.single['id']));
      await capture('inventory');
      await tester.tap(find.text('汰换合同'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('一键填充'));
      await tester.pumpAndSettle();
      expect(find.textContaining('已选 0 / 10'), findsOneWidget);
      await tester.tap(find.byType(CloseButton).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('设置').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pumpAndSettle();
      expect(l.prefs['desktopLibrary'], false);
      expect(find.text('库主页'), findsNothing);
      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pumpAndSettle();
      expect(find.text('库主页'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await l.db.close();
    }, skip: !Platform.isWindows);
  }
}
