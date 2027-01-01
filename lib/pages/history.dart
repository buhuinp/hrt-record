import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'overview.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final list = store.doses.where((d) => d.mode == store.mode).toList();
        final cs = context.colorScheme;
        if (list.isEmpty) {
          return ListView(
            padding: EdgeInsets.fromLTRB(16, context.contentTopPadding, 16, context.bottomInset + 24),
            children: [
              CardBox(
                child: Text(
                  '暂无用药记录',
                  style: AppTextStyle.body.of(context).copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          );
        }
        final grouped = <String, List<DoseEvent>>{};
        for (final d in list) {
          final key = formatDate(d.timeMs);
          grouped.putIfAbsent(key, () => []).add(d);
        }
        final days = grouped.keys.toList();
        return ListView(
          padding: EdgeInsets.fromLTRB(16, context.contentTopPadding, 16, context.bottomInset + 24),
          children: [
            for (final day in days) ...[
              SectionTitle(day),
              for (final d in grouped[day]!) DoseCard(dose: d, showDelete: true),
            ],
          ],
        );
      },
    );
  }
}
