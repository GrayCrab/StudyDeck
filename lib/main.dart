import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'data/database.dart';
import 'data/library.dart';
import 'domain/time.dart';
import 'features/home.dart';
import 'features/companion.dart';

void main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (args.contains('--companion')) {
    runApp(const Companion());
    return;
  }
  tz.initializeTimeZones();
  try {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final timer = StudyClock();
    final library = Library(
      LibraryDb.open(File('${dir.path}/study.sqlite')),
      timer.read,
    );
    await library.init();
    openAtLaunch = Platform.isWindows && args.contains('--desk');
    runApp(
      ProviderScope(
        overrides: [libraryProvider.overrideWithValue(library)],
        child: StudyDeck(timer),
      ),
    );
  } catch (e) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(child: SelectableText('无法打开学习档案，已保留原文件。\n$e')),
        ),
      ),
    );
  }
}

class StudyDeck extends StatelessWidget {
  final StudyClock timer;
  const StudyDeck(this.timer, {super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'StudyDeck',
    locale: const Locale('zh', 'CN'),
    supportedLocales: const [Locale('zh', 'CN')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: const Color(0xff171d25),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xff1b2838),
        contentTextStyle: TextStyle(color: Color(0xffe5eff9), fontSize: 14),
        actionTextColor: Color(0xff66c0f4),
      ),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xff66c0f4),
        surface: Color(0xff1b2838),
        secondary: Color(0xff83dea6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(),
        isDense: true,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size.square(48)),
      ),
    ),
    home: Home(timer),
  );
}
