import 'package:material_ui/material_ui.dart';

import '../../domain/session.dart';
import '../../domain/wallet.dart';
import '../../features/common.dart';
import '../../data/library.dart';
import '../../data/store.dart';
import 'catalog.dart';
import 'art.dart';

class TradeDialog extends StatefulWidget {
  final Library library;
  final String? initial;
  const TradeDialog(this.library, {super.key, this.initial});
  @override
  State<TradeDialog> createState() => _TradeDialogState();
}

class _TradeDialogState extends State<TradeDialog> {
  late final items = inventory(
    widget.library.events,
  )..sort((a, b) => wearValue(a['payload']).compareTo(wearValue(b['payload'])));
  late final entries = {for (final e in items) e['id'] as String: e};
  final chosen = <String>{};
  int rank = 0;
  bool busy = false;
  bool locked(String id) => (widget.library.prefs['locked'] ?? []).contains(id);
  @override
  void initState() {
    super.initState();
    final id = widget.initial;
    if (id != null && entries.containsKey(id) && !locked(id)) {
      final grade = quality(entries[id]!['payload']['type']);
      if (grade < 4) {
        rank = grade;
        chosen.add(id);
      }
    }
  }

  String? error;
  bool marked(String id) => [
    'fav',
    'display',
  ].any((key) => (widget.library.prefs[key] ?? []).contains(id));
  Future<void> submit(Contract contract, String summary) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final protected = chosen.where(marked).length;
      if (!await confirm(
            context,
            '确认签署汰换合同？',
            '将永久消耗 ${chosen.length} 件${rarity[rank]}，获得 1 件${rarity[rank + 1]}。不扣时分。\n${protected > 0 ? "包含 $protected 件收藏或展示品。\n" : ""}$summary\n确认后不能撤销。',
          ) ||
          !mounted)
        return;
      final result = await widget.library.buy(
        Purchase(uid(), Kind.trade, {'inputs': contract.ids}),
      );
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final need = requiredCount(rank);
    final available = items
        .where((e) => quality(e['payload']['type']) == rank)
        .toList();
    final contract = chosen.length == need
        ? Contract(chosen.toList(), entries)
        : null;
    final summary = contract == null
        ? '同等级可混合主题，按材料件数分配主题概率。'
        : [
            for (int i = 0; i < 3; i++)
              if (contract.parts.any((p) => p['box'] == i))
                '${boxes[i]} ${contract.parts.where((p) => p['box'] == i).length * 100 ~/ need}%',
            '磨损 ${decimal(contract.low)} – ${decimal(contract.high)} · 中心 ${decimal(contract.mean.round())}',
          ].join('   ');
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '汰换合同',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  CloseButton(
                    onPressed: busy ? () {} : () => Navigator.pop(context),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (int i = 0; i < 4; i++)
                    ChoiceChip(
                      label: Text(
                        rarity[i],
                        style: TextStyle(color: colors[i]),
                      ),
                      selected: rank == i,
                      onSelected: busy
                          ? null
                          : (_) => setState(() {
                              rank = i;
                              chosen.clear();
                              error = null;
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${rarity[rank]} × $need   →   ${rarity[rank + 1]} × 1     ·     已选 ${chosen.length} / $need',
                style: TextStyle(
                  color: colors[rank + 1],
                  fontWeight: FontWeight.bold,
                ),
              ),
              LayoutBuilder(
                builder: (_, b) {
                  final size = ((b.maxWidth - 30) / need).clamp(22.0, 66.0);
                  return Wrap(
                    spacing: 3,
                    runSpacing: 3,
                    children: [
                      for (int i = 0; i < need; i++)
                        Builder(
                          builder: (_) {
                            final id = chosen.elementAtOrNull(i);
                            return Tooltip(
                              message: id == null
                                  ? '在下方选择材料'
                                  : '点击移除 ${itemName(entries[id]!['payload'])}',
                              child: InkWell(
                                onTap: busy || id == null
                                    ? null
                                    : () => setState(() => chosen.remove(id)),
                                child: Container(
                                  width: size,
                                  height: size,
                                  decoration: BoxDecoration(
                                    color: const Color(0xff121c29),
                                    border: Border(
                                      bottom: BorderSide(
                                        width: 2,
                                        color: id == null
                                            ? muted
                                            : colors[rank],
                                      ),
                                    ),
                                  ),
                                  child: id == null
                                      ? const Icon(
                                          Icons.add,
                                          color: muted,
                                          size: 17,
                                        )
                                      : CustomPaint(
                                          painter: Relic(
                                            entries[id]!['payload'],
                                          ),
                                        ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    onPressed: busy || chosen.length == need
                        ? null
                        : () => setState(() {
                            for (final e in available) {
                              final String id = e['id'];
                              if (!marked(id) && !locked(id)) chosen.add(id);
                              if (chosen.length == need) break;
                            }
                          }),
                    child: const Text('一键填充'),
                  ),
                  TextButton(
                    onPressed: busy || chosen.isEmpty
                        ? null
                        : () => setState(chosen.clear),
                    child: const Text('清空'),
                  ),
                  if (MediaQuery.sizeOf(context).width >= 700)
                    const Text(
                      '优先低磨损，跳过收藏、展示和锁定品',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                ],
              ),
              Expanded(
                child: available.isEmpty
                    ? Center(child: Text('暂无${rarity[rank]}藏品'))
                    : GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 156,
                              mainAxisExtent: 126,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                            ),
                        itemCount: available.length,
                        itemBuilder: (c, i) {
                          final e = available[i], p = e['payload'];
                          final String id = e['id'];
                          final selected = chosen.contains(id);
                          return Tooltip(
                            message: '${attributes(p)}  #$id',
                            child: Material(
                              color: selected
                                  ? colors[rank].withValues(alpha: .22)
                                  : const Color(0xff172231),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                                side: BorderSide(
                                  color: selected
                                      ? colors[rank]
                                      : Colors.white10,
                                ),
                              ),
                              child: InkWell(
                                key: ValueKey('ingredient-$i'),
                                onTap:
                                    busy ||
                                        locked(id) ||
                                        (!selected && chosen.length >= need)
                                    ? null
                                    : () => setState(() {
                                        if (selected) {
                                          chosen.remove(id);
                                        } else {
                                          chosen.add(id);
                                        }
                                      }),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CustomPaint(
                                            size: const Size.square(58),
                                            painter: Relic(p),
                                          ),
                                          Text(
                                            itemName(p),
                                            style: TextStyle(
                                              color: colors[rank],
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            boxes[p['box']],
                                            style: const TextStyle(
                                              color: muted,
                                              fontSize: 12,
                                            ),
                                          ),
                                          Text(
                                            decimal(wearValue(p)),
                                            style: digits.copyWith(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      right: 5,
                                      top: 5,
                                      child: Icon(
                                        locked(id)
                                            ? Icons.lock
                                            : selected
                                            ? Icons.check_circle
                                            : marked(id)
                                            ? Icons.star
                                            : Icons.add_circle_outline,
                                        color: selected
                                            ? colors[rank]
                                            : marked(id)
                                            ? gold
                                            : muted,
                                        size: 17,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const Divider(),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 100),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(summary, style: const TextStyle(color: muted)),
                      if (contract != null)
                        Wrap(
                          spacing: 14,
                          children: [
                            for (int i = 0; i < 3; i++)
                              if (contract.parts.any((p) => p['box'] == i))
                                for (
                                  int j = offsets[rank + 1];
                                  j < offsets[rank + 2];
                                  j++
                                )
                                  Text(
                                    '${names[i][j]}  ${(100 * contract.parts.where((p) => p['box'] == i).length / need / (offsets[rank + 2] - offsets[rank + 1])).toStringAsFixed(2)}%',
                                    style: TextStyle(color: colors[rank + 1]),
                                  ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: gold)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: contract == null || busy
                    ? null
                    : () => submit(contract, summary),
                child: Text('汰换为${rarity[rank + 1]} · 无需时分'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
