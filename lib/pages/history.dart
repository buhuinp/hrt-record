import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'add_dose.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String _category = 'all';
  String _range = 'all';

  bool _inRange(DoseEvent d, int nowMs) {
    if (_range == 'all') return true;
    final days = _range == '7' ? 7 : 30;
    return nowMs - d.timeMs <= days * 86400000;
  }

  Color _catColor(String c) => switch (c) {
        'estrogen' => const Color(0xFFD6E4FF),
        'anti' => const Color(0xFFFFD9E2),
        'adjunct' => const Color(0xFFE6DAF7),
        'hair' => const Color(0xFFD5F2E8),
        _ => const Color(0xFFDDF3D8),
      };

  String _catIcon(String c) => switch (c) {
        'estrogen' => '💧',
        'anti' => '⊘',
        'adjunct' => '◉',
        'hair' => '✦',
        _ => '💉',
      };

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    final cs = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Card(
        shape: AppShape.full,
        onPressed: onTap,
        fill: selected ? cs.primaryContainer : cs.surfaceContainerHigh,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Text(
          label,
          style: AppTextStyle.subheadline.of(context, emphasized: true).copyWith(
              color: selected ? cs.onPrimaryContainer : cs.onSurfaceVariant),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final cs = context.colorScheme;
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final all = store.doses.where((d) => d.mode == store.mode).toList();
        final list = all
            .where((d) =>
                (_category == 'all' || categoryOfEster(d.ester) == _category) &&
                _inRange(d, nowMs))
            .toList();
        final cats = store.mode == 'transfem'
            ? const [
                ('all', '全部'),
                ('estrogen', '雌激素'),
                ('anti', '抗雄'),
                ('adjunct', '辅助用药'),
                ('hair', '毛发'),
              ]
            : const [
                ('all', '全部'),
                ('testosterone', '睾酮'),
                ('adjunct', '辅助用药'),
                ('hair', '毛发'),
              ];
        final grouped = <String, List<DoseEvent>>{};
        for (final d in list) {
          grouped.putIfAbsent(formatDate(d.timeMs), () => []).add(d);
        }
        final days = grouped.keys.toList();
        return ListView(
          padding: EdgeInsets.fromLTRB(
              16, context.contentTopPadding, 16, context.bottomInset + 24),
          children: [
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('历史统计',
                      style: AppTextStyle.footnote.of(context, emphasized: true)),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('${list.length}',
                          style: AppTextStyle.display.of(context, emphasized: true)),
                      const SizedBox(width: 8),
                      Text('条记录', style: AppTextStyle.subheadline.of(context)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (value, label) in cats)
                          _filterChip(label, _category == value,
                              () => setState(() => _category = value)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('筛选时间',
                      style: AppTextStyle.footnote.of(context, emphasized: true)),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('全部', _range == 'all',
                            () => setState(() => _range = 'all')),
                        _filterChip('近7天', _range == '7',
                            () => setState(() => _range = '7')),
                        _filterChip('近30天', _range == '30',
                            () => setState(() => _range = '30')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (list.isEmpty)
              CardBox(
                child: Text('暂无用药记录',
                    style: AppTextStyle.body.of(context).copyWith(color: cs.onSurfaceVariant)),
              ),
            for (final day in days) ...[
              SectionTitle(day),
              for (final d in grouped[day]!) _DoseHistoryCard(
                dose: d,
                color: _catColor(categoryOfEster(d.ester)),
                icon: _catIcon(categoryOfEster(d.ester)),
                onDelete: () => store.removeDose(d.id),
              ),
            ],
            const SizedBox(height: 8),
            PrimaryButton(
              label: '＋ 新增用药记录',
              onPressed: () => showAddDose(context),
            ),
          ],
        );
      },
    );
  }
}

class _DoseHistoryCard extends StatelessWidget {
  final DoseEvent dose;
  final Color color;
  final String icon;
  final VoidCallback onDelete;

  const _DoseHistoryCard({
    required this.dose,
    required this.color,
    required this.icon,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final dark = cs.brightness == Brightness.dark;
    final doseText = dose.route == 'patchRemove'
        ? '取下'
        : '${formatDose(dose.doseMG)} mg';
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dark ? color.withValues(alpha: 0.25) : color,
            ),
            child: Text(icon, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dose.title,
                    style: AppTextStyle.headline.of(context, emphasized: true)),
                const SizedBox(height: 2),
                Text(routeLabel(dose.route),
                    style: AppTextStyle.footnote.of(context).copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(doseText,
                  style: AppTextStyle.headline
                      .of(context, emphasized: true)
                      .copyWith(color: cs.primary)),
              Text(formatTime(dose.timeMs, withDate: false),
                  style: AppTextStyle.caption1.of(context).copyWith(color: cs.onSurfaceVariant)),
            ],
          ),
          TapFeedback(
            child: IconButton(
              onPressed: onDelete,
              icon: const GlyphIcon(Glyphs.close, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
