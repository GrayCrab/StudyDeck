import 'dart:convert';

const acPerLevel = 50;
int acLevel(int solved) => 1 + solved ~/ acPerLevel;
int nextAc(int solved) => acPerLevel - solved % acPerLevel;

const platforms = ['Codeforces', 'AtCoder', '牛客', 'QOJ', '洛谷'];
const _ids = ['Codeforces', 'AtCoder', 'Nowcoder', 'Qoj', 'Luogu'];
String verdict(String raw, bool accepted) {
  if (accepted) return 'AC';
  return switch (raw.trim().toUpperCase().replaceAll('_', ' ')) {
    'AC' || 'ACCEPTED' || 'ACCEPTED!' || 'OK' || '答案正确' || '通过' || '正确' => 'AC',
    '答案错误' || 'WRONG ANSWER' => 'WA',
    '运行超时' || '时间超限' || 'TIME LIMIT EXCEEDED' || 'TL' => 'TLE',
    '内存超限' || 'MEMORY LIMIT EXCEEDED' => 'MLE',
    '编译错误' || 'COMPILE ERROR' || 'COMPILATION ERROR' => 'CE',
    '段错误' || '浮点错误' || '执行出错' || '运行错误' || 'RUNTIME ERROR' => 'RE',
    'IDLENESS LIMIT EXCEEDED' => 'ILE',
    '格式错误' => 'PE',
    _ => raw.isEmpty ? '待定' : raw,
  };
}

class Submission {
  final int platform;
  final String key, title, result, url;
  final int? ms;
  const Submission(
    this.platform,
    this.key,
    this.title,
    this.result,
    this.ms,
    this.url,
  );
  (int, String) get problem => (platform, key);
  bool matches(String query) => '${platforms[platform]} $key $title $result'
      .toLowerCase()
      .contains(query);
}

class Training {
  final List<Submission> attempts;
  final List<Submission> solved;
  final List<String> handles;
  Training(this.attempts, this.solved, this.handles);
  factory Training.parse(String text) {
    final root = jsonDecode(text) as Map;
    if (root['submissions'] is! List)
      throw const FormatException('缺少 submissions');
    final accounts = root['accounts'] as Map? ?? {};
    final handles = [
      for (final key in _ids) (accounts[key] ?? '').toString().trim(),
    ];
    final rows = <Submission>[];
    final seen = <(int, String, String)>{};
    for (final Map row in root['submissions']) {
      final raw = row['platform'];
      final i = raw is int
          ? raw
          : _ids.indexWhere(
              (name) => name.toLowerCase() == raw.toString().toLowerCase(),
            );
      if (i < 0 || i >= platforms.length) continue;
      final account = (row['account'] ?? '').toString().trim().toLowerCase();
      if (handles[i].isNotEmpty &&
          account.isNotEmpty &&
          account != handles[i].toLowerCase())
        continue;
      final id = (row['id'] ?? '').toString();
      if (id.isEmpty || !seen.add((i, account, id))) continue;
      final key = (row['problemKey'] ?? '').toString().trim();
      final time = DateTime.parse(row['time']).millisecondsSinceEpoch;
      rows.add(
        Submission(
          i,
          key,
          row['title'] ?? key,
          verdict(row['verdict'] ?? '', row['accepted'] == true),
          time,
          row['url'] ?? '',
        ),
      );
    }
    rows.sort((a, b) => b.ms!.compareTo(a.ms!));
    final unique = <(int, String), Submission>{};
    for (final a in rows) {
      if (a.result == 'AC' && a.key.isNotEmpty) unique[a.problem] = a;
    }
    final luogu = root['luoguPassedProblems'] as Map?;
    if (luogu != null &&
        (handles[4].isEmpty || luogu['account'].toString() == handles[4])) {
      for (final Map p in luogu['problems'] ?? []) {
        final key = (p['key'] ?? '').toString().trim();
        if (key.isNotEmpty)
          unique.putIfAbsent(
            (4, key),
            () => Submission(
              4,
              key,
              p['title'] ?? key,
              'AC',
              null,
              p['url'] ?? '',
            ),
          );
      }
    }
    final solved = unique.values.toList()
      ..sort((a, b) => (b.ms ?? 0).compareTo(a.ms ?? 0));
    return Training(rows, solved, handles);
  }
}
