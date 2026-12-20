import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../domain/time.dart';
import 'model.dart';
part 'vista.dart';

const heroSprite = [
  '    ddddd   ',
  '   dgggggd  ',
  '  dgghhgggd ',
  ' dggggggggd ',
  ' dggddffffd ',
  ' dggdfdfdfd ',
  '  dgdffffd  ',
  '   drrrrrd  ',
  '  drraaahad ',
  '  drdaadfad ',
  ' drraaaadd  ',
  'drrdggggd   ',
  ' ddadddad   ',
];
const monsters = [
  [
    '    dddd   ',
    '  ddabbadd ',
    ' dabbbbbb ad',
    'dabbhbbbbbd',
    'dabddbbddbd',
    'daahbbbhbad',
    ' daaaaaaad ',
    '  ddddddd  ',
  ],
  [
    '  b  b  b  ',
    '  ab b ba  ',
    'b  ddddd  b',
    ' bdaaaaadb ',
    '  ddbabdd  ',
    ' addaaddaa ',
    'addaaaaadda',
    '  dahhh ad ',
    '  daa aaad ',
    ' daadddaad ',
  ],
  [
    'b    h    b',
    'ab  hhh  ba',
    ' abbghggba ',
    '  daaaaad  ',
    ' ddrrarrdd ',
    'daada a daad',
    'daahhhhaad ',
    ' ddbbbbdd  ',
    '  aadddaa  ',
    ' aadd ddaa ',
  ],
];

class Battle extends StatefulWidget {
  final Json data;
  final bool caption;
  const Battle(this.data, {super.key, this.caption = true});
  @override
  State<Battle> createState() => _BattleState();
}

class _BattleState extends State<Battle> {
  final time = ValueNotifier<double>(0);
  final watch = Stopwatch()..start();
  late Timer timer;
  @override
  void initState() {
    super.initState();
    final interval = widget.data['eco'] == true ? 67 : 34;
    timer = Timer.periodic(Duration(milliseconds: interval), (pulse) {
      if (TickerMode.valuesOf(context).enabled &&
          [
            AppLifecycleState.resumed,
            AppLifecycleState.inactive,
          ].contains(WidgetsBinding.instance.lifecycleState))
        time.value = widget.data['demo'] == true
            ? pulse.tick * interval / 1000
            : watch.elapsedMilliseconds / 1000;
    });
  }

  @override
  void didUpdateWidget(Battle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data['elapsed'] != oldWidget.data['elapsed']) {
      watch.reset();
      time.value = 0;
    }
  }

  @override
  void dispose() {
    timer.cancel();
    time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: BattleArt(widget.data, time)),
        if (widget.caption)
          Positioned(
            left: 12,
            bottom: 7,
            child: Text(
              widget.data['wave'] == 0
                  ? '营地训练 · 无掉落'
                  : '第 ${widget.data['wave']} 波 · ${foes[widget.data['map']][tier(widget.data['wave'])]} · 余 ${widget.data['remaining']} 分',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                shadows: [Shadow(blurRadius: 3)],
              ),
            ),
          ),
      ],
    ),
  );
}
