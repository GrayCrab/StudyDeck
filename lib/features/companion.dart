import 'dart:io';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../domain/time.dart';
import '../games/aquarium/pond.dart';
import 'common.dart';
import '../games/expedition/battle.dart';

const companionChannel = MethodChannel('studydeck/companion');
bool openAtLaunch = false;

class CompanionBridge {
  final Json Function() snapshot;
  Process? child;
  bool starting = false;
  bool get showing => child != null;
  CompanionBridge(this.snapshot) {
    if (openAtLaunch)
      WidgetsBinding.instance.addPostFrameCallback((_) => open());
  }
  Future<void> open() async {
    if (starting || showing) return;
    starting = true;
    try {
      final p = await Process.start(Platform.resolvedExecutable, [
        '--companion',
      ]);
      child = p;
      p.stdout.drain<void>();
      p.stderr.drain<void>();
      p.stdin.done.catchError((Object _) {});
      p.exitCode.then((_) {
        if (child == p) child = null;
      });
      await send();
    } finally {
      starting = false;
    }
  }

  Future<void> send() async {
    try {
      child?.stdin.writeln(jsonEncode(snapshot()));
      await child?.stdin.flush();
    } on IOException {
      child = null;
    }
  }

  void dispose() {
    child?.stdin.close();
  }
}

class Companion extends StatefulWidget {
  const Companion({super.key});
  @override
  State<Companion> createState() => _CompanionState();
}

class _CompanionState extends State<Companion> {
  Json? data;
  bool pinned = true, hover = false;
  @override
  void initState() {
    super.initState();
    stdin
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          (line) {
            if (mounted) setState(() => data = jsonDecode(line));
          },
          onDone: () => companionChannel.invokeMethod('close'),
          onError: (Object _) => companionChannel.invokeMethod('close'),
        );
  }

  @override
  Widget build(BuildContext context) {
    final s = data;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Material(
        color: panel,
        child: MouseRegion(
          onEnter: (_) => setState(() => hover = true),
          onExit: (_) => setState(() => hover = false),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (s != null)
                s['stage'] != null
                    ? Battle(Json.from(s['stage']))
                    : Pond(
                        s['ms'],
                        fish: List<int>.from(s['fish']),
                        decorations: List<String>.from(s['decor']),
                        visitor: s['visitor'],
                        light: s['light'] ?? 0,
                        eco: s['eco'],
                      ),
              Align(
                alignment: Alignment.topCenter,
                child: ColoredBox(
                  color: Colors.black38,
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (_) =>
                              companionChannel.invokeMethod('drag'),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              s?['title'] ?? 'StudyDeck',
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ),
                      Text(s?['clock'] ?? '', style: digits),
                      const SizedBox(width: 6),
                      if (hover) ...[
                        IconButton(
                          onPressed: () {
                            setState(() => pinned = !pinned);
                            companionChannel.invokeMethod('pin', pinned);
                          },
                          icon: Icon(
                            pinned ? Icons.push_pin : Icons.push_pin_outlined,
                            size: 16,
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              companionChannel.invokeMethod('close'),
                          icon: const Icon(Icons.close, size: 16),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: GestureDetector(
                  onPanStart: (_) => companionChannel.invokeMethod('resize'),
                  child: const Icon(
                    Icons.signal_cellular_4_bar,
                    size: 20,
                    color: Colors.white54,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
