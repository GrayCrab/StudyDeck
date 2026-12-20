import 'dart:ffi' as ffi;
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../data/library.dart';
import '../domain/time.dart';
import 'common.dart';

List<Json> resources(Library l, String id) => [
  for (final r in l.prefs['resources.$id'] ?? []) Map<String, dynamic>.from(r),
];

bool webAddress(String target) {
  final uri = Uri.tryParse(target);
  return uri != null &&
      ['http', 'https'].contains(uri.scheme) &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !target.contains(RegExp(r'[\s\\]'));
}

typedef _Ptr = ffi.Pointer<Utf16>;
typedef _Shell =
    ffi.IntPtr Function(ffi.IntPtr, _Ptr, _Ptr, _Ptr, _Ptr, ffi.Int32);
typedef _Open = int Function(int, _Ptr, _Ptr, _Ptr, _Ptr, int);

Future<void> openResource(String target) async {
  if (!webAddress(target) &&
      !await FileSystemEntity.isFile(target) &&
      !await FileSystemEntity.isDirectory(target)) {
    throw StateError('资源不存在，请重新添加：$target');
  }
  final open = ffi.DynamicLibrary.open(
    'shell32.dll',
  ).lookupFunction<_Shell, _Open>('ShellExecuteW');
  final p = target.toNativeUtf16();
  try {
    if (open(0, ffi.nullptr, p, ffi.nullptr, ffi.nullptr, 1) <= 32)
      throw StateError('无法打开 $target');
  } finally {
    malloc.free(p);
  }
}

Future<void> manageResources(BuildContext context, Library l, String id) async {
  final entries = resources(l, id);
  bool busy = false;
  await showDialog<void>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        Future<void> change(Future<void> Function() action) async {
          set(() => busy = true);
          await attempt(c, () async {
            await action();
            await l.preference('resources.$id', entries);
          });
          if (c.mounted)
            set(() {
              busy = false;
              entries
                ..clear()
                ..addAll(resources(l, id));
            });
        }

        Future<void> add(int mode) => change(() async {
          String? value;
          if (mode == 0) {
            value = (await FilePicker.platform.pickFiles())?.files.single.path;
          } else if (mode == 1) {
            value = await FilePicker.platform.getDirectoryPath();
          } else {
            String raw = '';
            value = await showDialog<String>(
              context: c,
              builder: (d) => AlertDialog(
                title: const Text('添加网址'),
                content: TextField(
                  autofocus: true,
                  decoration: const InputDecoration(hintText: 'https://'),
                  onChanged: (v) => raw = v,
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(d),
                    child: const Text('取消'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(d, raw.trim()),
                    child: const Text('添加'),
                  ),
                ],
              ),
            );
            if (value != null && !webAddress(value))
              throw StateError('请输入完整的 HTTP 或 HTTPS 网址');
          }
          if (value != null && !entries.any((r) => r['target'] == value))
            entries.add({'target': value, 'auto': false});
        });
        return AlertDialog(
          title: const Text('学习资源'),
          content: SizedBox(
            width: 530,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '勾选后，新一轮学习开始时自动打开。仅添加可信文件和应用。',
                    style: TextStyle(color: muted),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    children: [
                      for (final (i, name) in ['文件或程序', '文件夹', '网址'].indexed)
                        TextButton.icon(
                          onPressed: busy ? null : () => add(i),
                          icon: const Icon(Icons.add),
                          label: Text(name),
                        ),
                    ],
                  ),
                  for (final r in entries)
                    Row(
                      children: [
                        Checkbox(
                          value: r['auto'] == true,
                          onChanged: busy
                              ? null
                              : (v) => change(() async {
                                  r['auto'] = v;
                                }),
                        ),
                        Expanded(
                          child: Tooltip(
                            message: r['target'],
                            child: Text(
                              r['target'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '打开资源',
                          onPressed: () =>
                              attempt(c, () => openResource(r['target'])),
                          icon: const Icon(Icons.open_in_new),
                        ),
                        IconButton(
                          tooltip: '移除关联',
                          onPressed: busy
                              ? null
                              : () => change(() async {
                                  entries.remove(r);
                                }),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(c),
              child: const Text('完成'),
            ),
          ],
        );
      },
    ),
  );
}
