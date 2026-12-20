import '../domain/missions.dart';
import 'library.dart';
import '../domain/activity.dart';

enum Slot {
  frame('动态头像框'),
  profile('主页背景'),
  focus('专注计时器'),
  library('学习库皮肤');

  final String label;
  const Slot(this.label);
}

const rewards = [
  (Slot.frame, '流星环'),
  (Slot.profile, '星海群岛'),
  (Slot.focus, '静夜潮汐'),
  (Slot.library, '极光港'),
  (Slot.frame, '星芒冠'),
  (Slot.profile, '落日天际'),
  (Slot.focus, '日冕'),
  (Slot.library, '晨曦'),
  (Slot.profile, '行星轨道'),
  (Slot.frame, '星轨之翼'),
];

class SeasonStyle {
  final String season;
  final int tier;
  const SeasonStyle(this.season, this.tier);
  Slot get slot => rewards[tier - 1].$1;
  String get name => rewards[tier - 1].$2;
  String get id => '$season/$tier';
  int get seed => int.parse(season.replaceAll('-', ''));
  bool owned(Library l) => (l.prefs['xp.$season'] ?? 0) >= tier * passStep;
}

extension Outfits on Library {
  String get currentSeason =>
      calendarKey(zone, now()).toIso8601String().substring(0, 7);
  List<String> get wardrobeSeasons => ({
    currentSeason,
    for (final k in prefs.keys)
      if (RegExp(r'^xp\.[0-9]{4}-[0-9]{2}$').hasMatch(k)) k.substring(3),
  }.toList()..sort((a, b) => b.compareTo(a)));
  SeasonStyle? equipped(Slot slot) {
    final String? id = prefs['outfit.${slot.name}'];
    if (id == null || !RegExp(r'^[0-9]{4}-[0-9]{2}/([1-9]|10)$').hasMatch(id))
      return null;
    final item = SeasonStyle(id.substring(0, 7), int.parse(id.substring(8)));
    return item.slot == slot && item.owned(this) ? item : null;
  }

  Future<void> equip(SeasonStyle item, {bool reset = false}) => write(() async {
    if (item.tier < 1 || item.tier > rewards.length || !item.owned(this))
      throw StateError('尚未解锁该外观');
    await db.pref('outfit.${item.slot.name}', reset ? null : item.id);
  });
}
