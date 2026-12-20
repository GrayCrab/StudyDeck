part of 'battle.dart';

class BattleArt extends CustomPainter {
  final Json d;
  final ValueNotifier<double> timer;
  BattleArt(this.d, this.timer) : super(repaint: timer);
  @override
  bool shouldRepaint(BattleArt old) => true;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final int map = d['map'], hero = d['hero'], wave = d['wave'];
    final t = timer.value + (d['elapsed'] as int) / 1000;
    final demo = d['demo'] == true;
    final w = max(172.0, 136 * size.width / size.height);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / w, size.height / 136);
    final g = _Vista(canvas, w, map, t);
    g.landscape();
    if (wave == 0 && !demo) {
      g.camp(d, hero);
    } else {
      final rank = demo ? 2 : tier(wave);
      final phase = demo
          ? (t / 10).clamp(0.0, 1.0)
          : rank == 2
          ? t % 60 / 60
          : t % 20 / 20;
      g.duel(d, hero, rank, phase);
    }
    g.foreground();
    canvas.restore();
  }
}

class _Vista {
  final Canvas c;
  final double w, t;
  final int map;
  final Paint p = Paint()..isAntiAlias = false;
  _Vista(this.c, this.w, this.map, this.t);
  static const dark = 0xff10192d, light = 0xffffefc7;
  int get mint => [0xffb9ef94, 0xffffb760, 0xff91eaff][map];
  int get moss => [0xff47977e, 0xffb95042, 0xff7967be][map];
  int get shadow => [0xff123444, 0xff432134, 0xff23224c][map];
  int get far => [0xff39717a, 0xff883f41, 0xff414076][map];
  void box(num x, num y, num width, num height, int color) {
    c.drawRect(
      Rect.fromLTWH(
        x.roundToDouble(),
        y.roundToDouble(),
        width.ceilToDouble(),
        height.ceilToDouble(),
      ),
      p..color = Color(color),
    );
  }

  void orb(double x, double y, double r, int color) {
    final rect = Rect.fromCircle(center: Offset(x, y), radius: r);
    p.shader = RadialGradient(
      colors: [Color(color), Color(color).withValues(alpha: 0)],
    ).createShader(rect);
    c.drawRect(rect, p);
    p.shader = null;
  }

  void pine(double x, double y, double h, int col) {
    box(x - 1, y - h, 2, h, col);
    for (int j = 0; j < 5; j++) {
      final len = h * (.055 + .025 * j);
      for (int k = 1; k <= 4; k++) {
        box(
          x - k * len * .25,
          y - h + h * j * .15 + k * h * .045,
          len * k * .5 + 1,
          h * .055,
          col,
        );
      }
    }
  }

  void landscape() {
    const sky = [
      [Color(0xff1b5368), Color(0xff83d9cc), Color(0xffffd992)],
      [Color(0xff481f4d), Color(0xffd65546), Color(0xffffbf64)],
      [Color(0xff101038), Color(0xff523e89), Color(0xffec9bcc)],
    ];
    final bg = Rect.fromLTWH(0, 0, w, 112);
    p.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0, .41, .78],
      colors: sky[map],
    ).createShader(bg);
    c.drawRect(bg, p);
    p.shader = null;
    final sun = w * .64;
    orb(sun, 35, 43, 0xcaffde98);
    for (int j = -10; j <= 10; j++) {
      final a = sqrt(106 - j * j);
      box(sun - a, 35 + j, 2 * a, 1, map == 2 ? 0xffdbedff : 0xfffff4cb);
    }
    for (int i = 0; i < 22; i++) {
      final x = (i * 71 + t * .9) % (w + 55) - 55, y = (13 + i * 37 % 44);
      box(x, y, 9 + i % 6 * 4, 1, 0x44ffffff);
      box(x + 6, y - 2, 5 + i % 4 * 3, 2, 0x26fffbed);
    }
    for (int layer = 0; layer < 3; layer++) {
      for (int i = 0; i < w; i += 2) {
        final a = i * .047 + layer * 15;
        final y =
            44 +
            layer * 12 +
            9 * sin(a) +
            3 * cos(a * 2.7) +
            2 * sin(a * 5) +
            5 * cos(a * .27);
        box(i, y, 2, 106 - y, [0x40645982, 0x8d334969, far][layer]);
      }
    }
    if (map == 0) {
      for (int i = 0; i < w / 10; i++)
        pine(i * 10.0, 87, 19 + 12 * sin(i * 13), 0x88527771);
    }
    for (int i = 0; i < 7; i++) {
      final x = w * (.26 + .065 * i), y = 61 + (i * 23 % 11);
      box(x, y, 6, 24, 0x8a213d56);
      box(x - 2, y - 2, 10, 3, 0x8a213d56);
      if (i == 4 || i == 1) box(x, y + 4, w * .07, 3, 0x8a213d56);
    }
    box(0, 81, w, 27, far);
    box(0, 81, w, 2, 0x70fff2c5);
    for (int i = 0; i < 85; i++) {
      final x = (i * 59 + sin(i + t) * 3) % w;
      box(
        x,
        83 + i % 20,
        3 + i % 11,
        1,
        (x - sun).abs() < 16 ? 0x99ffebb0 : 0x447ee8e0,
      );
    }
    for (final flip in [false, true]) {
      c.save();
      if (flip) {
        c.translate(w, 0);
        c.scale(-1, 1);
      }
      for (int i = 0; i < 7; i++) {
        final x = w * (.32 - i * .05);
        if (map == 0)
          pine(
            x,
            106,
            38 + i * 6 + 17 * sin(i * .7),
            i < 3 ? 0xcc224654 : shadow,
          );
        else {
          final y = 73 - i * 6 + 7 * sin(i * 4);
          box(x, y, 11, 57, shadow);
          box(x, y, 11, 2, moss);
          box(x + 3, y + 5, 2, 16, far);
          if (i.isEven) box(x, y + 5, 21, 4, shadow);
          if (map == 1) box(x + 7, y + 8, 1, 23, 0xfff68a49);
        }
      }
      if (map == 0) {
        for (int i = 0; i < 10; i++) {
          final x = i * w * .034, y = 5 + 7 * sin(i + 1);
          box(x, 0, 14, y + 3, shadow);
          box(x, y + 3, 8, 5, 0xff195054);
          box(x + 3, y + 6, 1, 5 + i % 4 * 4, shadow);
          box(x + 1, y + 10, 3, 2, moss);
        }
        box(0, 0, 9, 108, dark);
      }
      c.restore();
    }
    for (int i = 0; i < 42; i++) {
      final x = (53 * i + t * 2) % w, y = (i * 11 - t * 3) % 94;
      box(x, y, 1, 1, i % 4 == 0 ? mint : 0x88fff6b9);
    }
    box(0, 106, w, 31, dark);
    box(0, 104, w, 4, moss);
    box(0, 104, w, 1, mint);
    for (int i = 0; i < w; i += 3) {
      final k = (sin(i * 12) * 3 + 4);
      box(i, 108, 3, k, shadow);
      box(i, 103 - k * .3, 2, k * .6, i % 2 == 0 ? mint : moss);
      box(i, 116 + k, 2 + k, 2, shadow);
    }
  }

  void foreground() {
    for (final x in [w * .09, w * .89]) {
      box(x, 81, 2, 24, dark);
      box(x - 2, 80, 6, 5, 0xffb66a41);
      box(x - 1, 76, 4, 5, 0xffffb04a);
      box(x, 74 + sin(t * 11) * 2, 2, 6, light);
      orb(x + 1, 77, 16, 0xbaff9339);
    }
    for (int i = 0; i < 20; i++) {
      final x = (i * 37 + t * 1.9) % w, y = 82 + 12 * sin(i * 5 + t * .64);
      orb(x, y, 3, 0x7cffee80);
      box(x, y, 1, 1, light);
    }
  }

  void sprite(
    List<String> rows,
    double x,
    double y,
    double unit,
    Map<String, int> palette,
  ) {
    for (int j = 0; j < rows.length; j++)
      for (int i = 0; i < rows[j].length; i++) {
        final color = palette[rows[j][i]];
        if (color != null) box(x + unit * i, y + unit * j, unit, unit, color);
      }
  }

  int tint(Json data) =>
      [0xfff4554b, 0xffba7340, 0xffcedde6, 0xffffd458][data['dye']];
  int power(int h) => [0xff59edff, 0xffff923e, 0xffbafa80][h];
  void player(Json data, int h, double x, double step, double slash) {
    final gear = data['gear'], accent = power(h), cape = tint(data);
    final stride = sin(t * 18) * step;
    final y = 73.0 - stride.abs() * 3 + sin(t * 3) * .9;
    box(x - 2, 103, 28, 2, 0x8506061e);
    if (gear[2] >= 0)
      for (int i = 0; i < 5; i++) box(x - i * 5, 102, 3, 1, cape);
    for (int i = 0; i < 2; i++) {
      final leg = x + 6 + i * 9 + (i == 0 ? stride : -stride) * 4;
      box(leg, y + 24, 5, 6, dark);
      box(leg, y + 29, 7, 2, dark);
    }
    for (int i = 0; i < (gear[1] >= 0 ? 17 : 11); i++) {
      box(
        x + 6 - i,
        y + 14 + sin(t * 5 - i * .32) * 2 + i * .2,
        2,
        gear[1] >= 0 ? 8 : 4,
        cape,
      );
    }
    sprite(heroSprite, x, y, 2, {
      'd': dark,
      'g': h == 0 ? 0xffd6eaff : accent,
      'r': cape,
      'a': accent,
      'h': light,
      'f': 0xffffbb7a,
    });
    if (h == 1)
      for (int i = 0; i < 6; i++)
        box(x + 9 - i * 2, y - 9 + i * 2, 4 + i * 4, 2, 0xffb58df1);
    if (h == 2) box(x + 15, y + 3, 12, 2, accent);
    final blade = gear[0] >= 0 ? cape : light;
    final a = -1.28 + slash * 1.96;
    for (int i = 0; i < 19; i++) {
      box(
        x + 21 + i * cos(a),
        y + 17 + i * sin(a),
        h == 0 ? 3 : 2,
        2,
        h == 1 ? 0xffb68154 : blade,
      );
    }
    if (h == 1) orb(x + 22 + 18 * cos(a), y + 18 + 18 * sin(a), 7, 0xffff962a);
    if (h == 2)
      for (int i = -10; i <= 10; i++)
        box(x + 24 + cos(i * .14) * 5, y + 17 + i, 2, 2, accent);
  }

  void camp(Json data, int h) {
    final x = w * .66;
    for (int j = 0; j < 27; j++) {
      box(x - j, 78 + j, 2 * j + 1, 1, j % 5 == 0 ? 0xffa95840 : 0xffd77845);
      box(x - j * .44, 78 + j, 1 + j * .48, 1, 0xff55343d);
    }
    box(x - 1, 61, 2, 19, dark);
    for (int i = 0; i < 17; i++)
      box(x + i, 61 + sin(t * 4 - i * .28) * 1.6, 1, 10, tint(data));
    box(x + 4, 65, 3 + data['flag'] * 2, 2, light);
    final f = w * .49;
    orb(f, 97, 27, 0xbbff882e);
    box(f - 9, 101, 18, 3, 0xff593534);
    for (int i = 0; i < 6; i++) {
      final v = 5 + 9 * (.5 + .5 * sin(t * 7 + i * 3));
      box(f - 6 + i * 2, 101 - v, 3, v, 0xffff793b);
      box(f - 6 + i * 2, 102 - v * .57, 2, v * .57, 0xffffe685);
      box(f + sin(i + t) * 5, 99 - (t * 12 + i * 3) % 23, 1, 1, light);
    }
    player(data, h, w * .39 - 19, 0, 0);
  }

  void duel(Json data, int h, int rank, double phase) {
    final boss = rank == 2, finale = boss && phase > .83;
    final enter = Curves.easeOutCubic.transform((phase / .14).clamp(0.0, 1.0));
    final attack = ((phase - .14) / .78).clamp(0.0, 1.0);
    final beat =
        (attack *
            (data['demo'] == true
                ? 5
                : boss
                ? 24
                : 8)) %
        1;
    final slash = ((beat - .28) / .28).clamp(0.0, 1.0);
    final recoil = 1 - ((beat - .56) / .36).clamp(0.0, 1.0);
    final wind = sin((beat / .32).clamp(0.0, 1.0) * pi);
    final contact = beat >= .56 && phase < .92;
    final strike = sin(slash * pi);
    final unit = boss
        ? 4.0
        : rank == 1
        ? 3.0
        : 2.0;
    final center = w * .5;
    final hx =
        center -
        (h == 0 ? 47 : 66) -
        (.32 * w - 38) *
            (1 -
                enter +
                Curves.easeInOut.transform(
                  ((phase - .92) / .08).clamp(0.0, 1.0),
                )) +
        strike * 14 -
        wind * 3;
    final ex =
        center + 16 + (w * .5 - 16) * (1 - enter) + (contact ? recoil * 5 : 0);
    final ey =
        104 -
        monsters[rank].length * unit -
        sin(t * 4).abs() * (rank == 0 ? 6 : 2);
    final accent = power(h);
    player(data, h, hx, 1 - enter, beat < .56 ? slash : recoil);
    if (phase < .92) {
      box(ex, 103, unit * 11, 2, 0x88050715);
      if (boss && map == 0) {
        for (final sign in [-1, 1]) {
          for (int i = 0; i < 6; i++) {
            final x = ex + 22 + sign * (12 + i * 4),
                y = ey + 16 - i * 4 + 2 * sin(t * 3);
            box(x - 3, y, 7, 10, 0xff432b30);
            box(x - 2, y, 3, 7, 0xffbc7642);
            if (i > 2) {
              box(x - 7, y - 5, 15, 6, 0xff348852);
              box(x - 5, y - 7, 11, 3, mint);
            }
          }
        }
      }
      sprite(monsters[rank], ex, ey, unit, {
        'a': contact && recoil > .69
            ? 0xfffd895e
            : [boss ? 0xffa46740 : 0xff5e9948, 0xffb35742, 0xff7061c2][map],
        'b': mint,
        'd': dark,
        'h': light,
        'r': 0xffff5041,
        'g': 0xffffbb39,
      });
      if (map == 1) {
        box(ex - 3, ey + 6, unit * 6, unit * 2, 0xffadb1a8);
        box(ex - 1, ey + 8, unit * 4, 2, 0xffffb440);
      } else if (map == 2) {
        for (int i = 0; i < 7; i++)
          box(
            ex + unit * 9 + i * 2,
            ey + 4 + i + sin(t * 5) * 3,
            4,
            3,
            0xffbfbfff,
          );
      }
      if (boss)
        for (int j = 0; j < 3; j++)
          box(ex + unit * (3 + j * 2), ey - 3, unit, unit + 1, 0xffffd461);
      final bar = unit * 11;
      box(ex - 1, ey - 11, bar + 2, 5, dark);
      box(ex, ey - 10, bar * (1 - attack), 3, boss ? 0xffffa33d : 0xfff45562);
      if (beat < .28 && attack > 0) orb(hx + 24, 86, wind * 12, 0xbaffdd81);
      if (slash > 0 && beat < .65) {
        final ox = hx + 21, target = ex + unit * 3;
        if (h == 0) {
          for (int k = 0; k < 26; k++) {
            final angle = -1.28 + slash * 2.25 - k * .044;
            final len = 26 + 6 * sin(k * pi / 26);
            box(
              ox + len * cos(angle),
              88 + len * sin(angle),
              3,
              finale ? 5 : 3,
              k < 6 ? light : accent,
            );
          }
        }
        for (int k = 0; k < 12; k++) {
          final u = (slash - k * .023).clamp(0.0, 1.0);
          final y =
              88 -
              (h == 1
                  ? 17 * sin(pi * u)
                  : h == 0
                  ? 10 * sin(pi * u)
                  : 0);
          box(
            ox + (target - ox) * u,
            y,
            3,
            h == 1 ? 6 : 2,
            k < 3 ? light : accent,
          );
        }
        if (finale)
          for (int k = 0; k < 20; k++)
            box(
              target - 16 + k * 2,
              54 + sin(k + t) * 8 + slash * 38,
              2,
              5,
              accent,
            );
      }
      if (contact) {
        orb(ex + unit * 3, 88, 17 * recoil, 0xdfffba59);
        for (int i = 0; i < (finale ? 24 : 11); i++) {
          final r = (1 - recoil) * (13 + i % 4 * 5);
          box(
            ex + unit * 3 + cos(i * 5) * r,
            88 + sin(i * 5) * r,
            2,
            2,
            i.isEven ? light : accent,
          );
        }
      }
    } else {
      final v = (phase - .92) / .08;
      for (int i = 0; i < 21; i++) {
        box(
          ex + unit * 5 + sin(i * 17) * v * 36,
          89 + cos(i * 17) * v * 32,
          3 * (1 - v),
          3 * (1 - v),
          mint,
        );
      }
      final x = ex + (hx - ex) * v, y = 90 - 22 * sin(pi * v);
      orb(x, y, 12, 0xccffc044);
      box(x - 2, y - 3, 5, 6, 0xffffcf3c);
      box(x - 1, y - 2, 2, 4, light);
    }
  }
}
