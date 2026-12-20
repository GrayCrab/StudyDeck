import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import '../data/library.dart';
import '../data/backup.dart';
import '../data/merge.dart';
import '../domain/time.dart';
import '../domain/wallet.dart';
import 'common.dart';
import 'cover.dart';

class Transfer extends StatefulWidget {
  final Library l;
  const Transfer(this.l, {super.key});
  @override
  State<Transfer> createState() => _TransferState();
}

class _TransferState extends State<Transfer> {
  Library get l => widget.l;
  bool include = true, busy = false;
  Future<Uint8List> exportBytes(bool pics) async {
    final records = await snapshot(l);
    final images = <String, Uint8List>{};
    if (pics) {
      final dir = await covers();
      for (final s in records['subjects']!) {
        for (final key in ['cover', 'background']) {
          final h = s[key];
          if (h == null || images.containsKey(h)) continue;
          final f = File('${dir.path}/$h');
          if (await f.exists()) images[h] = await f.readAsBytes();
        }
      }
    }
    return pack(records, l.device, l.now(), images);
  }

  Future<void> save() async {
    if (!await confirm(
      context,
      '导出学习档案',
      '${l.active != null ? "本次进行中的学习尚未包含。\n" : ""}档案含明文备注，请妥善保管。',
    ))
      return;
    final bytes = await exportBytes(include);
    final date = stamp(
      l,
      l.now(),
    ).replaceAll('-', '').replaceAll(':', '').replaceAll(' ', '_');
    final path = await FilePicker.platform.saveFile(
      fileName: 'StudyDeck_$date.zip',
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (path == null) return;
    if (Platform.isWindows) await File(path).writeAsBytes(bytes, flush: true);
    await l.preference('export', l.now());
    if (mounted) message(context, '已导出档案');
  }

  Future<bool> decide(String title, String left, String right) async {
    if (!mounted) throw StateError('操作取消');
    final value = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(left),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(right),
          ),
        ],
      ),
    );
    if (value == null) throw StateError('已取消导入');
    return value;
  }

  Future<List<File>> backups() async {
    final dir = await getApplicationSupportDirectory();
    return dir
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'rollback_\d+\.zip$').hasMatch(f.path))
        .toList()
      ..sort((a, b) => b.path.compareTo(a.path));
  }

  Future<void> load([File? rollback]) async {
    if (l.active != null) throw StateError('请先结束当前学习');
    File? file = rollback;
    if (file == null) {
      final chosen = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );
      if (chosen == null) return;
      file = File(chosen.files.single.path!);
    }
    check(await file.length() <= maxArchive, '文件超过 500 MB');
    final package = await compute(unpack, await file.readAsBytes());
    validate(package.data, l.now());
    final thumbs = <String, Uint8List>{};
    for (final entry in package.images.entries) {
      thumbs[entry.key] = await compute(reduce, entry.value);
    }
    final plan = rollback == null
        ? await planImport(l, package, decide)
        : Plan(package.data, {}, package, digest(await snapshot(l)));
    if (!mounted) return;
    if (!await confirm(
      context,
      rollback == null ? '导入预览' : '恢复快照并替换现有学习和游戏数据？',
      plan.preview(l),
    ))
      return;
    if (rollback != null &&
        (!mounted || !await confirm(context, '再次确认恢复', '当前记录和游戏事件会被快照替换。')))
      return;
    final dir = await getApplicationSupportDirectory();
    final snapshotFile = File('${dir.path}/rollback_${l.now()}.zip');
    final bytes = await exportBytes(true);
    await snapshotFile.writeAsBytes(bytes, flush: true);
    check(sha(await snapshotFile.readAsBytes()) == sha(bytes), '回滚快照保存失败');
    final images = await covers();
    for (final entry in package.images.entries) {
      final path = '${images.path}/${entry.key}';
      if (!await File(path).exists())
        await File(path).writeAsBytes(entry.value, flush: true);
      await File('$path.thumb').writeAsBytes(thumbs[entry.key]!, flush: true);
    }
    final before = l.saved.total;
    await commitPlan(l, plan, restore: rollback != null);
    if (mounted)
      message(
        context,
        '档案已处理 · 净变化 ${l.saved.total < before ? "−" : "+"}${clock((l.saved.total - before).abs())}',
      );
    for (final f in (await backups()).skip(3)) {
      await f.delete();
    }
  }

  Future<void> run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() => busy = true);
    await attempt(context, fn);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      section('数据管理'),
      Text(
        '已结束记录 ${l.sessions.where((s) => s['state'] == 'done' && s['deleted'] != true).length} 条 · 最近导出 ${l.prefs['export'] == null ? '暂无' : stamp(l, l.prefs['export'])}',
      ),
      SwitchListTile(
        value: include,
        title: const Text('导出包含封面与背景'),
        onChanged: (v) => setState(() => include = v),
      ),
      if (busy) const LinearProgressIndicator(),
      Wrap(
        spacing: 10,
        children: [
          FilledButton(
            onPressed: busy ? null : () => run(save),
            child: const Text('导出学习档案'),
          ),
          OutlinedButton(
            onPressed: busy ? null : () => run(() => load()),
            child: const Text('导入 ZIP'),
          ),
        ],
      ),
      ExpansionTile(
        title: const Text('恢复导入前快照'),
        children: [
          FutureBuilder(
            future: backups(),
            builder: (c, s) => Column(
              children: [
                for (final f in s.data ?? <File>[])
                  ListTile(
                    title: Text(f.uri.pathSegments.last),
                    onTap: () => run(() => load(f)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}
