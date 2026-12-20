import 'dart:math';

class Gate {
  final double at;
  final int gem, rock;
  const Gate(this.at, this.gem, this.rock);
}

class Sprint {
  final int route;
  late final List<Gate> gates;
  double time = 0, position = 1, impact = -1;
  int lane = 1,
      combo = 0,
      best = 0,
      score = 0,
      hits = 0,
      crystals = 0,
      index = 0;
  bool shield = false;
  String feedback = '';
  bool get done => time >= 30;
  Sprint(this.route, {int layout = 0}) {
    final rng = Random(71 + route + layout * 101);
    gates = [];
    int last = 1;
    for (double t = 2.3; t < 29.9; t += [1.22, 1.02, .88][route] - .006 * t) {
      final gem = (last + rng.nextInt(3) - 1).clamp(0, 2);
      gates.add(Gate(t, gem, (gem + 1 + rng.nextInt(2)) % 3));
      last = gem;
    }
  }
  void move(int target) => lane = target.clamp(0, 2);
  void tick(double dt) {
    if (done || dt <= 0) return;
    final until = min(30.0, time + dt);
    void glide(double to) {
      final step = (to - time) * 9;
      position += (lane - position).clamp(-step, step);
      time = to;
    }

    while (index < gates.length && gates[index].at <= until) {
      final gate = gates[index++];
      glide(gate.at);
      impact = time;
      if (position.round() == gate.gem) {
        crystals++;
        combo++;
        best = max(best, combo);
        final points = 10 + 2 * min(10, combo - 1);
        score += points.toInt();
        if (combo % 5 == 0) shield = true;
        feedback = combo % 5 == 0 ? '护盾就绪  +$points' : '+$points';
      } else if (position.round() == gate.rock && shield) {
        shield = false;
        feedback = '护盾抵挡';
      } else {
        combo = 0;
        if (position.round() == gate.rock) {
          hits++;
          score = max(0, score - 10);
          feedback = '撞击  −10';
        } else {
          feedback = '错过';
        }
      }
    }
    glide(until);
  }
}
