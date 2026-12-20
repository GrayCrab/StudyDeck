import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() {
  const rate = 22050;
  final data = ByteData(44 + rate * 2);
  void tag(int at, String s) {
    for (final n in s.codeUnits) {
      data.setUint8(at++, n);
    }
  }

  void number(int at, int n) => data.setUint32(at, n, Endian.little);
  tag(0, 'RIFF');
  number(4, 36 + rate * 2);
  tag(8, 'WAVEfmt ');
  number(16, 16);
  number(20, 65537);
  number(24, rate);
  number(28, rate * 2);
  number(32, 1048578);
  tag(36, 'data');
  number(40, rate * 2);
  for (int i = 0; i < rate; i++) {
    double amp = 0;
    for (int j = 0; j < 4; j++) {
      final t = i / rate - .08 * j;
      if (t >= 0) {
        final f = 2 * pi * [392, 587, 784, 988][j] * t;
        amp +=
            sin(f) * exp(-8 * t) * min(1, t * 80) +
            .2 * sin(2.01 * f) * exp(-15 * t);
      }
    }
    data.setInt16(44 + 2 * i, (amp * 6700).round(), Endian.little);
  }
  File(
    'assets/games/cases/chime.wav',
  ).writeAsBytesSync(data.buffer.asUint8List());
}
