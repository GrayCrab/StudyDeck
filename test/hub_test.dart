import 'package:flutter_test/flutter_test.dart';
import 'package:study_deck/domain/mastery.dart';
import 'package:study_deck/domain/time.dart';
import 'package:study_deck/features/resources.dart';
import 'package:study_deck/features/subject_art.dart';

void main() {
  test('mastery only changes at the eight hour thresholds', () {
    for (final (i, h) in steps.indexed) {
      expect(mastery(h * hour), i);
      if (h > 0) expect(mastery(h * hour - 1), i - 1);
    }
    expect(mastery(9999 * hour), 7);
  });
  test('different default subjects have distinct artwork', () {
    expect(
      [
        '模拟电子技术',
        'acm',
        '数据结构',
        '线性代数',
        '高等数学',
        '英语阅读',
        '物理',
      ].map(subjectStyle).toSet().length,
      7,
    );
  });
  test('website resources require explicit web URLs', () {
    expect(webAddress('https://example.com/path?a=1&b=2'), true);
    for (final bad in [
      'file:///C:/demo.exe',
      'javascript:alert(1)',
      'https://',
      'https://example.com a',
      'https://user:pass@example.com',
    ]) {
      expect(webAddress(bad), false);
    }
  });
}
