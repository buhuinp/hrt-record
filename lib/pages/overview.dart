import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../pk.dart';
import '../store.dart';
import '../ui.dart';
import 'add_dose.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final nowH = nowMs / 3600000.0;
        final pts = simulatePk(
          doses: store.doses,
          mode: store.mode,
          weightKg: store.weightKg,
          nowMs: nowMs,
          daysBack: _days,
          hoursAhead: 12,
          params: store.pk,
        );
        final current = levelAt(store.doses, store.mode, store.weightKg, nowH, params: store.pk);
        final isE2 = store.mode == 'transfem';
        final unit = isE2 ? 'pg/mL' : 'ng/dL';
        final cs = context.colorScheme;
        final today = DateTime.fromMillisecondsSinceEpoch(nowMs);
        final todays = store.doses
            .where((d) =>
                d.mode == store.mode &&
                DateTime.fromMillisecondsSinceEpoch(d.timeMs).year == today.year &&
                DateTime.fromMillisecondsSinceEpoch(d.timeMs).month == today.month &&
                DateTime.fromMillisecondsSinceEpoch(d.timeMs).day == today.day)
            .toList();
        final recent = store.doses.where((d) => d.mode == store.mode).take(5).toList();
        final plans = store.plans.where((p) => p.mode == store.mode).toList();
        final lowSupplies = store.supplies.entries
            .where((e) => e.value <= defaultDoseFor(e.key) * 7)
            .toList();

        return ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            context.contentTopPadding,
            16,
            context.bottomInset + 24,
          ),
          children: [
            SegmentedControl<String>(
              segments: const [
                ('transfem', '雌二醇模式'),
                ('transmasc', '睾酮模式'),
              ],
              value: store.mode,
              onChanged: (v) => store.setMode(v),
            ),
            const SizedBox(height: 14),
            CardBox(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '当前估算 ${isE2 ? '雌二醇' : '睾酮'}',
                    style: AppTextStyle.subheadline
                        .of(context, emphasized: true)
                        .copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        current.toStringAsFixed(current >= 100 ? 0 : 1),
                        style: AppTextStyle.display
                            .of(context, emphasized: true)
                            .copyWith(color: cs.onSurface),
                      ),
                      const SizedBox(width: 8),
                      Text(unit,
                          style: AppTextStyle.subheadline
                              .of(context)
                              .copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '基于药代动力学模型的估算值，仅供参考，不作为用药依据。',
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            CardBox(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '近 $_days 天估算曲线',
                            style: AppTextStyle.headline
                                .of(context, emphasized: true)
                                .copyWith(color: cs.onSurface),
                          ),
                        ),
                        Text(unit,
                            style: AppTextStyle.footnote
                                .of(context)
                                .copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SegmentedControl<int>(
                      segments: const [(3, '3 天'), (7, '7 天'), (30, '30 天')],
                      value: _days,
                      onChanged: (v) => setState(() => _days = v),
                    ),
                  ),
                  const SizedBox(height: 6),
                  LevelChart(points: pts, nowH: nowH, unit: unit, color: cs.primary),
                ],
              ),
            ),
            const SizedBox(height: 4),
            PrimaryButton(label: '＋ 记录用药', onPressed: () => showAddDose(context)),
            if (lowSupplies.isNotEmpty) ...[
              const SizedBox(height: 8),
              CardBox(
                padding: const EdgeInsets.all(14),
                child: Text(
                  '库存提醒：${lowSupplies.map((e) => '${esterLabel(e.key)} 剩 ${formatDose(e.value)} mg').join('，')}',
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .copyWith(color: cs.primary),
                ),
              ),
            ],
            if (plans.isNotEmpty) ...[
              SectionTitle('今日方案'),
              for (final p in plans)
                CardBox(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: ListRow(
                    title: Text('${p.times.join(' / ')} · ${esterLabel(p.ester)}'),
                    subtitle: Text('${formatDose(p.doseMG)} mg · ${routeLabel(p.route)}'),
                    trailing: TapFeedback(
                      child: FilledButton(
                        onPressed: () {
                          store.addDose(DoseEvent(
                            id: newId(),
                            mode: store.mode,
                            ester: p.ester,
                            route: p.route,
                            doseMG: p.doseMG,
                            timeMs: DateTime.now().millisecondsSinceEpoch,
                          ));
                        },
                        child: const Text('记录'),
                      ),
                    ),
                  ),
                ),
            ],
            SectionTitle('今日用药（${todays.length}）'),
            if (todays.isEmpty)
              CardBox(
                child: Text('今天还没有记录',
                    style: AppTextStyle.body
                        .of(context)
                        .copyWith(color: cs.onSurfaceVariant)),
              )
            else
              for (final d in todays) DoseCard(dose: d),
            SectionTitle('最近记录'),
            if (recent.isEmpty)
              CardBox(
                child: Text('暂无用药记录，点击上方按钮添加第一条。',
                    style: AppTextStyle.body
                        .of(context)
                        .copyWith(color: cs.onSurfaceVariant)),
              )
            else
              for (final d in recent) DoseCard(dose: d),
          ],
        );
      },
    );
  }
}

class DoseCard extends StatelessWidget {
  final DoseEvent dose;
  final bool showDelete;

  const DoseCard({super.key, required this.dose, this.showDelete = false});

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final doseText = dose.route == 'patchRemove'
        ? '取下'
        : '${formatDose(dose.doseMG)} mg';
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: ListRow(
        title: Text(dose.title),
        subtitle: Text('${routeLabel(dose.route)} · ${formatTime(dose.timeMs)}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              doseText,
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: cs.primary),
            ),
            if (showDelete)
              TapFeedback(
                child: IconButton(
                  onPressed: () => HrtStore.instance.removeDose(dose.id),
                  icon: const GlyphIcon(Glyphs.close),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
