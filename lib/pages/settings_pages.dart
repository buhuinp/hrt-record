import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'update_page.dart';

class PlanSettingsPage extends StatelessWidget {
  const PlanSettingsPage({super.key});

  Future<void> _add(BuildContext context) async {
    final plan = await showFloatingDialog<MedPlan>(
      context: context,
      child: _PlanDialog(mode: HrtStore.instance.mode),
    );
    if (plan != null) HrtStore.instance.addPlan(plan);
  }

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final list = store.plans.where((p) => p.mode == store.mode).toList();
        return ListView(
          padding: EdgeInsets.fromLTRB(
              16, context.contentTopPadding, 16, context.bottomInset + 32),
          children: [
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Text(
                '用药方案会显示在概览页「今日方案」，到点可一键记录。',
                style: AppTextStyle.footnote.of(context),
              ),
            ),
            for (final p in list)
              CardBox(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: ListRow(
                  title: Text('${esterLabel(p.ester)} · ${formatDose(p.doseMG)} mg'),
                  subtitle: Text('${routeLabel(p.route)} · ${p.times.join(' / ')}'),
                  trailing: TapFeedback(
                    child: IconButton(
                      onPressed: () => store.removePlan(p.id),
                      icon: const GlyphIcon(Glyphs.close),
                    ),
                  ),
                ),
              ),
            if (list.isEmpty)
              CardBox(
                child: Text('暂无方案，点击下方按钮添加。',
                    style: AppTextStyle.body.of(context)),
              ),
            const SizedBox(height: 8),
            PrimaryButton(label: '＋ 添加用药方案', onPressed: () => _add(context)),
          ],
        );
      },
    );
  }
}

class _PlanDialog extends StatefulWidget {
  final String mode;
  const _PlanDialog({required this.mode});

  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  late String _ester;
  late String _route;
  late final TextEditingController _doseCtl;
  final _timesCtl = TextEditingController(text: '08:00');

  @override
  void initState() {
    super.initState();
    _ester = widget.mode == 'transfem' ? 'EV' : 'TC';
    _route = routesForEster(_ester).first;
    _doseCtl = TextEditingController(text: formatDose(defaultDoseFor(_ester)));
  }

  @override
  void dispose() {
    _doseCtl.dispose();
    _timesCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final esters = widget.mode == 'transfem' ? kTransfemEsters : kTransmascEsters;
    return AlertDialog(
      title: '添加用药方案',
      hasFields: true,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in esters.take(12))
                  TapFeedback(
                    child: Card(
                      shape: AppShape.full,
                      onPressed: () => setState(() {
                        _ester = e;
                        final routes = routesForEster(e);
                        if (!routes.contains(_route)) _route = routes.first;
                        _doseCtl.text = formatDose(defaultDoseFor(e));
                      }),
                      fill: _ester == e
                          ? context.colorScheme.primaryContainer
                          : context.colorScheme.surfaceContainerHigh,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Text(esterLabel(e), style: AppTextStyle.caption1.of(context)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _doseCtl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(hintText: '剂量 mg'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _timesCtl,
              decoration: const InputDecoration(hintText: '时间，逗号分隔，如 08:00,20:00'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () {
            final dose = double.tryParse(_doseCtl.text.trim().replaceAll(',', '.')) ?? 0;
            if (dose <= 0) return;
            final times = _timesCtl.text
                .split(RegExp(r'[,，\s]+'))
                .where((s) => s.trim().isNotEmpty)
                .toList();
            Navigator.of(context).pop(MedPlan(
              id: newId(),
              mode: widget.mode,
              ester: _ester,
              route: _route,
              doseMG: dose,
              times: times.isEmpty ? const ['08:00'] : times,
            ));
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}

class SuppliesPage extends StatelessWidget {
  const SuppliesPage({super.key});

  Future<void> _edit(BuildContext context, String ester, double current) async {
    final v = await showFloatingDialog<String>(
      context: context,
      child: InputDialog(
        title: '设置库存 · ${esterLabel(ester)}',
        value: current > 0 ? formatDose(current) : '',
        suffixText: 'mg',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
    );
    if (v == null) return;
    final n = double.tryParse(v.trim().replaceAll(',', '.'));
    if (n != null) await HrtStore.instance.setSupply(ester, n);
  }

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final esters = store.mode == 'transfem' ? kTransfemEsters : kTransmascEsters;
        return ListView(
          padding: EdgeInsets.fromLTRB(
              16, context.contentTopPadding, 16, context.bottomInset + 32),
          children: [
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Text(
                '记录库存后，每次新增用药会自动扣减剩余量；点击可修改。',
                style: AppTextStyle.footnote.of(context),
              ),
            ),
            for (final e in esters)
              CardBox(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                onTap: () => _edit(context, e, store.supplies[e] ?? 0),
                child: ListRow(
                  title: Text(esterLabel(e)),
                  trailing: Text(
                    store.supplies[e] != null
                        ? '${formatDose(store.supplies[e]!)} mg'
                        : '未设置',
                    style: AppTextStyle.subheadline.of(context, emphasized: true),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class SharePage extends StatelessWidget {
  const SharePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final today = store.doses.where((d) =>
        d.mode == store.mode &&
        DateTime.fromMillisecondsSinceEpoch(d.timeMs).year ==
            DateTime.fromMillisecondsSinceEpoch(nowMs).year &&
        DateTime.fromMillisecondsSinceEpoch(d.timeMs).month ==
            DateTime.fromMillisecondsSinceEpoch(nowMs).month &&
        DateTime.fromMillisecondsSinceEpoch(d.timeMs).day ==
            DateTime.fromMillisecondsSinceEpoch(nowMs).day).toList();
    final latest = store.doses.where((d) => d.mode == store.mode).isEmpty
        ? null
        : store.doses.firstWhere((d) => d.mode == store.mode);
    final summary = StringBuffer()
      ..writeln('HRT 血药记录摘要')
      ..writeln('模式：${store.mode == 'transfem' ? '雌二醇' : '睾酮'}')
      ..writeln('今日用药：${today.length} 次')
      ..writeln('最近用药：${latest == null ? '暂无' : '${latest.title} ${formatDose(latest.doseMG)} mg（${formatTime(latest.timeMs)}）'}')
      ..writeln('记录总数：${store.doses.length}');
    final backup = const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'doses': store.doses.map((e) => e.toJson()).toList(),
      'labs': store.labs.map((e) => e.toJson()).toList(),
      'plans': store.plans.map((e) => e.toJson()).toList(),
    });
    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, context.contentTopPadding, 16, context.bottomInset + 32),
      children: [
        SectionTitle('分享摘要'),
        CopyRow(title: '复制用药摘要', value: summary.toString(), subtitle: '点击复制'),
        SectionTitle('备份数据'),
        CopyRow(title: '复制完整 JSON 备份', value: backup, subtitle: '包含用药、化验与方案'),
        const SizedBox(height: 8),
        Text('导入备份可在「组件与功能」页面中粘贴 JSON 完成。',
            style: AppTextStyle.caption1.of(context)),
      ],
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, context.contentTopPadding, 16, context.bottomInset + 32),
      children: [
        CardBox(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('HRT 血药', style: AppTextStyle.title2.of(context, emphasized: true)),
              const SizedBox(height: 6),
              Text('版本 v$kAppVersion · 功能移植自 Kira HRT Tracker，界面使用 prism_ui，血药曲线基于 Transgender-HRT-Tracker 药代动力学模型。',
                  style: AppTextStyle.footnote.of(context)),
            ],
          ),
        ),
        CopyRow(title: 'Kira-HRT-Tracker 仓库', value: kRepoUrl, subtitle: '点击复制'),
        CopyRow(title: 'prism_ui 界面基础', value: 'https://github.com/chen08209/prism_ui', subtitle: '点击复制'),
        const SizedBox(height: 8),
        Text(
          '免责声明：本应用提供的药代动力学曲线与估算数值仅作个人记录参考，不是医疗器械，亦不构成医疗诊断或处方建议。请遵医嘱定期复查。',
          style: AppTextStyle.footnote.of(context).copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    const langs = [
      ('zh', '简体中文'), ('zh-TW', '繁體中文'), ('yue', '粵語'),
      ('en', 'English'), ('ja', '日本語'), ('ko', '한국어'), ('tr', 'Türkçe'),
    ];
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => ListView(
        padding: EdgeInsets.fromLTRB(
            16, context.contentTopPadding, 16, context.bottomInset + 32),
        children: [
          CardBox(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Column(
              children: [
                for (final (code, label) in langs)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => store.setLanguage(code),
                    child: ListRow(
                      title: Text(label),
                      trailing: store.language == code
                          ? GlyphIcon(Glyphs.check, color: context.colorScheme.primary)
                          : const SizedBox(width: 24),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
