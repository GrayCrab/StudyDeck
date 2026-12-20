import 'package:uuid/uuid.dart';
import '../games/cases/catalog.dart';
import 'wallet.dart';
import 'missions.dart';

class LevelDrop {
  final String track;
  final int level;
  LevelDrop(this.track, this.level);
  String get label => track.startsWith('pass-')
      ? '${track.substring(5)} 通行证 · 第 ${level - 1} 阶'
      : '${track == "study" ? "学习" : "ACM"} Lv.$level';
  String get id =>
      const Uuid().v5('2997bc22-947e-4b9d-81f1-11cb9f25c8c4', '$track/$level');
  int theme(String device) =>
      int.parse(digest([device, track, level]).substring(0, 8), radix: 16) %
      boxes.length;
  Purchase order(String device) => Purchase(id, Kind.box, {
    'track': track,
    'level': level,
    'box': theme(device),
  });
  bool matches(Purchase p, String device) =>
      (track == 'study' ||
          track == 'acm' ||
          (RegExp(r'^pass-[0-9]{4}-(0[1-9]|1[0-2])$').hasMatch(track) &&
              level <= passLimit + 1)) &&
      level >= 2 &&
      p.kind == Kind.box &&
      p.id == id &&
      p.params['box'] == theme(device);
}
