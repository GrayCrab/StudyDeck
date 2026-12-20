import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_deck/data/season_style.dart';
import 'package:study_deck/domain/missions.dart';
import 'package:study_deck/features/season_art.dart';

void main() {
  test('each tier has a unique style and months vary', () {
    expect(rewards.length, passLimit);
    expect(rewards.map((r) => r.$2).toSet().length, passLimit);
    expect(rewards.map((r) => r.$1).toSet(), Slot.values.toSet());
    for (int i = 1; i <= passLimit; i++) {
      expect(
        SeasonStyle('2026-12', i).tint,
        isNot(SeasonStyle('2027-01', i).tint),
      );
    }
  });
  testWidgets('animated frames pause when energy saving is enabled', (t) async {
    for (final i in [1, 5, 10]) {
      Widget avatar(bool eco) => MaterialApp(
        home: Center(
          child: Framed(
            SeasonStyle('2026-12', i),
            const CircleAvatar(radius: 29),
            eco: eco,
          ),
        ),
      );
      await t.pumpWidget(avatar(false));
      await t.pump(const Duration(milliseconds: 800));
      expect(t.binding.hasScheduledFrame, true);
      await t.pumpWidget(avatar(true));
      await t.pumpAndSettle();
      expect(t.binding.hasScheduledFrame, false);
    }
  });
}
