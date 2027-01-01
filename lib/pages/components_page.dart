import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'add_dose.dart';
import 'labs.dart';

/// Ported Kira components and features, rebuilt on prism_ui.
class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key});

  @override
  State<ComponentsPage> createState() => _ComponentsPageState();
}

class _ComponentsPageState extends State<ComponentsPage> {
  bool _switchValue = true;
  String _segment = 'a';
  double _slider = 0.5;

  Future<void> _exportBackup() async {
    final store = HrtStore.instance;
    final json = const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'doses': store.doses.map((e) => e.toJson()).toList(),
      'labs': store.labs.map((e) => e.toJson()).toList(),
    });
    if (!mounted) return;
    await showFloatingDialog<void>(
      context: context,
      child: AlertDialog(
        title: '导出备份',
        child: CopyRow(title: '点击复制 JSON 备份', value: json),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  Future<void> _importBackup() async {
    final ctl = TextEditingController();
    final result = await showFloatingDialog<String>(
      context: context,
      child: AlertDialog(
        title: '导入备份',
        hasFields: true,
        child: TextField(
          controller: ctl,
          maxLines: 4,
          decoration: const InputDecoration(hintText: '粘贴导出的 JSON 备份'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(ctl.text),
            child: const Text('导入'),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (result == null || result.trim().isEmpty) return;
    try {
      final data = jsonDecode(result) as Map<String, dynamic>;
      final store = HrtStore.instance;
      var count = 0;
      for (final raw in (data['doses'] as List? ?? const [])) {
        if (raw is Map) {
          final d = DoseEvent.fromJson(raw.cast<String, dynamic>());
          if (d.id.isNotEmpty && !store.doses.any((e) => e.id == d.id)) {
            store.doses.add(d);
            count++;
          }
        }
      }
      for (final raw in (data['labs'] as List? ?? const [])) {
        if (raw is Map) {
          final l = LabResult.fromJson(raw.cast<String, dynamic>());
          if (l.id.isNotEmpty && !store.labs.any((e) => e.id == l.id)) {
            store.labs.add(l);
            count++;
          }
        }
      }
      store.doses.sort((a, b) => b.timeMs.compareTo(a.timeMs));
      store.labs.sort((a, b) => b.timeMs.compareTo(a.timeMs));
      await store.save();
      if (mounted) {
        await showAppAlert(context, title: '导入完成', body: '已导入 $count 条记录。');
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: '导入失败', body: '文件格式不正确：$e');
      }
    }
  }

  Future<void> _editWeight() async {
    final store = HrtStore.instance;
    final v = await showFloatingDialog<String>(
      context: context,
      child: InputDialog(
        title: '修改体重',
        value: store.weightKg.toStringAsFixed(0),
        suffixText: 'kg',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (s) {
          final n = double.tryParse((s ?? '').trim());
          if (n == null || n < 20 || n > 400) return '请输入 20–400 之间的体重';
          return null;
        },
      ),
    );
    if (v == null) return;
    final n = double.tryParse(v.trim());
    if (n != null) await store.setWeight(n);
  }

  Future<void> _pickTime() async {
    final now = formatTime(DateTime.now().millisecondsSinceEpoch);
    final v = await showFloatingDialog<String>(
      context: context,
      child: InputDialog(
        title: '时间选择',
        value: now,
        hintText: 'YYYY-MM-DD HH:mm',
        validator: (s) {
          try {
            parseDateTimeText(s ?? '');
            return null;
          } catch (e) {
            return e.toString();
          }
        },
      ),
    );
    if (v != null && mounted) {
      await showAppAlert(context, title: '已选择时间', body: formatTime(parseDateTimeText(v)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final store = HrtStore.instance;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, context.contentTopPadding, 16, context.bottomInset + 24),
      children: [
        SectionTitle('液态玻璃'),
        Container(
          height: 110,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(colors: [cs.primary, cs.tertiary, cs.secondary]),
          ),
          child: LiquidGlass(
            style: store.theme.glass.toStyle(cs),
            borderRadius: BorderRadius.circular(18),
            child: Center(
              child: Text(
                'LiquidGlass · 液态玻璃',
                style: AppTextStyle.headline.of(context, emphasized: true),
              ),
            ),
          ),
        ),
        SectionTitle('弹窗与表单'),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: () => showAppAlert(
            context,
            title: '免责声明',
            body: '本软件提供的药代动力学曲线与估算数值仅作个人记录参考，不是医疗器械，亦不构成医疗诊断或处方建议。请遵医嘱定期复查。',
          ),
          child: const ListRow(title: Text('DisclaimerModal · 免责声明'), trailing: GlyphIcon(Glyphs.chevronForward)),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: () => showAppAlert(
            context,
            title: '公告',
            body: 'Kira 组件已移植：提示弹窗、输入弹窗、底部弹层、时间选择、体重编辑、数据导入导出。',
          ),
          child: const ListRow(title: Text('NoticeModal · 公告提示'), trailing: GlyphIcon(Glyphs.chevronForward)),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: _editWeight,
          child: const ListRow(title: Text('WeightEditorModal · 体重编辑'), trailing: GlyphIcon(Glyphs.chevronForward)),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: _pickTime,
          child: const ListRow(title: Text('TimePage · 日期时间选择'), trailing: GlyphIcon(Glyphs.chevronForward)),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: () => showFormSheet<void>(
            context: context,
            builder: (_) => const _DemoSheet(),
          ),
          child: const ListRow(title: Text('BottomSheet · 底部弹层'), trailing: GlyphIcon(Glyphs.chevronForward)),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: () => showAddDose(context),
          child: const ListRow(title: Text('DoseFormModal · 用药表单'), trailing: GlyphIcon(Glyphs.chevronForward)),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: () => showAddLab(context),
          child: const ListRow(title: Text('LabResultForm · 化验表单'), trailing: GlyphIcon(Glyphs.chevronForward)),
        ),
        SectionTitle('基础控件'),
        CardBox(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Switch · 开关')),
                  Switch(value: _switchValue, onChanged: (v) => setState(() => _switchValue = v)),
                ],
              ),
              const SizedBox(height: 8),
              SegmentedControl<String>(
                segments: const [('a', '分段 A'), ('b', '分段 B'), ('c', '分段 C')],
                value: _segment,
                onChanged: (v) => setState(() => _segment = v),
              ),
              const SizedBox(height: 8),
              Text('Slider · 滑块 ${(_slider * 100).toStringAsFixed(0)}%', style: AppTextStyle.footnote.of(context)),
              Slider(value: _slider, onChanged: (v) => setState(() => _slider = v)),
              const SizedBox(height: 8),
              const LinearProgressIndicator(value: 0.62),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TonalChip(label: 'TonalChip', color: cs.primaryContainer, foregroundColor: cs.onPrimaryContainer),
                  TonalChip(label: 'Chip', color: cs.secondaryContainer, foregroundColor: cs.onSecondaryContainer),
                ],
              ),
            ],
          ),
        ),
        SectionTitle('折叠与复制'),
        AppCollapsible(
          title: 'Collapsible · 折叠面板',
          value: '点击展开/收起',
          child: const Text('这是移植自 Kira 的 Collapsible 组件，使用 prism_ui 的 Card/ListRow 重建。'),
        ),
        CopyRow(title: 'CopyRow · 点击复制', value: 'HRT 血药 · Kira 组件移植', subtitle: '点击整行复制到剪贴板'),
        SectionTitle('数据管理'),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: _exportBackup,
          child: const ListRow(title: Text('ExportSection · 导出备份'), trailing: GlyphIcon(Glyphs.copy)),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          onTap: _importBackup,
          child: const ListRow(title: Text('ImportSection · 导入备份'), trailing: GlyphIcon(Glyphs.chevronForward)),
        ),
        const SizedBox(height: 10),
        Text(
          '已移植组件：ColorPicker/主题、CoreAuthForm、DisclaimerModal、NoticeModal、DoseFormModal、LabResultForm、WeightEditorModal、TimePage、Collapsible、CopyRow、BottomSheet、Switch、Segmented、Slider、Progress、Chip、LiquidGlass。',
          style: AppTextStyle.caption1.of(context).copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _DemoSheet extends StatelessWidget {
  const _DemoSheet();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('底部弹层', style: AppTextStyle.title2.of(context, emphasized: true)),
          const SizedBox(height: 8),
          Text('移植自 Kira 的 FullScreenSheet / Sheet 组件。', style: AppTextStyle.body.of(context)),
          const SizedBox(height: 16),
          PrimaryButton(label: '关闭', onPressed: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}
