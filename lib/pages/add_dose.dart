import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'time_picker.dart';

Future<void> showAddDose(BuildContext context) {
  return Navigator.of(context).push<void>(PageRouteBuilder(
    pageBuilder: (_, __, ___) => const DoseFormPage(),
    transitionsBuilder: (_, anim, __, child) =>
        FadeTransition(opacity: anim, child: child),
  ));
}

class DoseFormPage extends StatefulWidget {
  const DoseFormPage({super.key});

  @override
  State<DoseFormPage> createState() => _DoseFormPageState();
}

class _DoseFormPageState extends State<DoseFormPage> {
  final _customCtl = TextEditingController();
  final _rateCtl = TextEditingController(text: '50');
  final _wearCtl = TextEditingController(text: '84');

  late String _mode;
  late String _category;
  late String _ester;
  late String _route;
  late double _dose;
  late int _timeMs;
  int _tier = 2;
  String _gelSite = 'arm';
  String _message = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final store = HrtStore.instance;
    _mode = store.mode;
    _ester = _mode == 'transfem' ? 'EV' : 'TC';
    _category = categoryOfEster(_ester);
    final routes = routesForEster(_ester);
    _route = routes.contains('sublingual') ? 'sublingual' : routes.first;
    _dose = defaultDoseFor(_ester);
    _timeMs = DateTime.now().millisecondsSinceEpoch;
  }

  @override
  void dispose() {
    _customCtl.dispose();
    _rateCtl.dispose();
    _wearCtl.dispose();
    super.dispose();
  }

  List<String> get _categories => _mode == 'transfem'
      ? const ['estrogen', 'anti', 'adjunct', 'hair']
      : const ['testosterone', 'adjunct', 'hair'];

  void _applyTemplate(DoseTemplate t) {
    setState(() {
      _mode = t.mode;
      _ester = t.ester;
      _category = categoryOfEster(t.ester);
      final routes = routesForEster(t.ester);
      _route = routes.contains(t.route) ? t.route : routes.first;
      _dose = t.doseMG;
      final tier = t.extras['sublingualTier'];
      if (tier is num) _tier = tier.toInt().clamp(0, 3).toInt();
      final site = t.extras['gelSite'];
      if (site is String) _gelSite = site;
      if (t.customName != null) _customCtl.text = t.customName!;
      _message = '';
    });
  }

  void _pickCategory(String c) {
    final list = estersInCategory(_mode, c);
    if (list.isEmpty) return;
    setState(() {
      _category = c;
      _ester = list.first;
      final routes = routesForEster(_ester);
      if (!routes.contains(_route)) _route = routes.first;
      _dose = defaultDoseFor(_ester);
      _message = '';
    });
  }

  void _pickEster(String e) {
    setState(() {
      _ester = e;
      _category = categoryOfEster(e);
      final routes = routesForEster(e);
      if (!routes.contains(_route)) _route = routes.first;
      _dose = defaultDoseFor(e);
      _message = '';
    });
  }

  void _bumpDose(int dir) {
    final step = doseStepFor(_ester);
    setState(() {
      _dose = (_dose + step * dir).clamp(step, 10000).toDouble();
      final rounded = (_dose * 100).round() / 100;
      _dose = rounded;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showDoseTimePicker(context, initialMs: _timeMs);
    if (picked != null && mounted) setState(() => _timeMs = picked);
  }

  Map<String, dynamic> _extras() {
    final extras = <String, dynamic>{};
    if (_route == 'sublingual') extras['sublingualTier'] = _tier;
    if (_route == 'gel') extras['gelSite'] = _gelSite;
    if (_route == 'patchApply') {
      final rate = double.tryParse(_rateCtl.text.trim().replaceAll(',', '.'));
      final wear = double.tryParse(_wearCtl.text.trim().replaceAll(',', '.'));
      if (rate != null && rate > 0) extras['releaseRateUGPerDay'] = rate;
      if (wear != null && wear > 0) extras['patchWearH'] = wear;
    }
    return extras;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_route != 'patchRemove' && _dose <= 0) {
      setState(() => _message = '请输入大于 0 的剂量');
      return;
    }
    _saving = true;
    final store = HrtStore.instance;
    store.addDose(DoseEvent(
      id: newId(),
      mode: _mode,
      ester: _ester,
      route: _route,
      doseMG: _route == 'patchRemove' ? 0 : _dose,
      timeMs: _timeMs,
      extras: _extras(),
      customName: _ester == 'CUSTOM' ? _customCtl.text.trim() : null,
    ));
    if (store.mode != _mode) {
      store.setMode(_mode);
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _saveTemplate() {
    final store = HrtStore.instance;
    store.addTemplate(DoseTemplate(
      id: newId(),
      mode: _mode,
      ester: _ester,
      route: _route,
      doseMG: _dose,
      extras: _extras(),
      customName: _ester == 'CUSTOM' ? _customCtl.text.trim() : null,
    ));
    setState(() => _message = '已存为模板');
  }

  void _showTemplates() {
    final store = HrtStore.instance;
    showFloatingDialog<void>(
      context: context,
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) => AlertDialog(
          title: '模板 ${store.templates.length}/10',
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final t in store.templates)
                  CardBox(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    onTap: () {
                      Navigator.of(context).pop();
                      _applyTemplate(t);
                    },
                    child: ListRow(
                      title: Text(t.label),
                      trailing: TapFeedback(
                        child: IconButton(
                          onPressed: () => store.removeTemplate(t.id),
                          icon: const GlyphIcon(Glyphs.close),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('关闭'),
            ),
          ],
        ),
      ),
    );
  }

  Color _categoryColor(String c, bool dark) {
    final base = switch (c) {
      'estrogen' => const Color(0xFFDCE8FF),
      'anti' => const Color(0xFFFFE3C2),
      'adjunct' => const Color(0xFFE9DDF7),
      'hair' => const Color(0xFFD5F2E8),
      _ => const Color(0xFFDDF3D8),
    };
    return dark ? base.withValues(alpha: 0.22) : base;
  }

  String _routeIcon(String r) => switch (r) {
        'sublingual' => '▽',
        'gel' => '💧',
        'injection' => '💉',
        'oral' => '⊘',
        'patchApply' => '▣',
        'patchRemove' => '⇱',
        'nasal' => '👃',
        'sc' => '💉',
        'pellet' => '⬭',
        _ => '•',
      };

  Widget _tab(String label, bool selected, VoidCallback onTap) {
    final cs = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Card(
        shape: AppShape.full,
        onPressed: onTap,
        fill: selected ? cs.primaryContainer : cs.surfaceContainerHigh,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          label,
          style: AppTextStyle.subheadline.of(context, emphasized: true).copyWith(
              color: selected ? cs.onPrimaryContainer : cs.onSurfaceVariant),
        ),
      ),
    );
  }

  Widget _routeTile(String r, double width) {
    final cs = context.colorScheme;
    final selected = _route == r;
    return TapFeedback(
      child: GestureDetector(
        onTap: () => setState(() {
          _route = r;
          _message = '';
        }),
        child: Container(
          width: width,
          height: 76,
          decoration: BoxDecoration(
            color: selected ? cs.primaryContainer : cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
            border: selected
                ? Border.all(color: cs.primary, width: 1.6)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_routeIcon(r), style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(
                routeLabel(r),
                style: AppTextStyle.footnote.of(context, emphasized: true).copyWith(
                    color: selected ? cs.onPrimaryContainer : cs.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _esterPill(String e, double width) {
    final cs = context.colorScheme;
    final selected = _ester == e;
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Card(
          shape: AppShape.all(18),
          onPressed: () => _pickEster(e),
          fill: selected ? cs.primaryContainer : cs.surfaceContainerHigh,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Center(
            child: Text(
              esterLabel(e),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.subheadline.of(context, emphasized: true).copyWith(
                  color: selected ? cs.onPrimaryContainer : cs.onSurface),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    final cs = context.colorScheme;
    final dark = cs.brightness == Brightness.dark;
    final screenW = MediaQuery.sizeOf(context).width;
    final routeW = (screenW - 40 - 24) / 4;
    final esterW = (screenW - 40 - 8) / 2;
    final routes = routesForEster(_ester);
    final esters = estersInCategory(_mode, _category);
    final doseBg = _categoryColor(_category, dark);
    final doseFg = dark ? cs.onSurface : const Color(0xFF172033);
    final presets = dosePresetsFor(_ester);
    final now = DateTime.now().millisecondsSinceEpoch;
    final isNow = (now - _timeMs).abs() < 5 * 60 * 1000;

    return HrtPage(
      title: '新增用药记录',
      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: RoundActionButton(
          glyph: Glyphs.close,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TapFeedback(
            child: Card(
              shape: AppShape.full,
              onPressed: _showTemplates,
              fill: cs.surfaceContainerHigh,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text('模板 ${store.templates.length}/10',
                  style: AppTextStyle.footnote.of(context, emphasized: true)),
            ),
          ),
        ),
      ],
      foot: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: SecondaryButton(label: '存为模板', onPressed: _saveTemplate),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: PrimaryButton(
                  label: _saving ? '已保存' : '✓ 保存记录',
                  onPressed: _saving ? null : _save,
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            20, context.contentTopPadding, 20, context.bottomInset + 24),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in store.templates)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TapFeedback(
                      child: Card(
                        shape: AppShape.full,
                        onPressed: () => _applyTemplate(t),
                        fill: cs.surfaceContainerHigh,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Text('⚡ ${t.label}',
                            style: AppTextStyle.subheadline.of(context, emphasized: true)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in _categories)
                  _tab(kCategoryLabels[c] ?? c, _category == c, () => _pickCategory(c)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in routes) _routeTile(r, routeW),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 0,
            children: [
              for (final e in esters) _esterPill(e, esterW),
            ],
          ),
          if (_ester == 'CUSTOM') ...[
            const SizedBox(height: 4),
            TextField(
              controller: _customCtl,
              decoration: const InputDecoration(hintText: '自定义药物名称'),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: doseBg,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  esterLabel(_ester),
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(color: doseFg),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _doseStepBtn('−', doseFg, () => _bumpDose(-1)),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            formatDose(_dose),
                            style: AppTextStyle.display
                                .of(context, emphasized: true)
                                .copyWith(color: doseFg, fontSize: 44),
                          ),
                          Text('mg',
                              style: AppTextStyle.footnote
                                  .of(context)
                                  .copyWith(color: doseFg.withValues(alpha: 0.7))),
                        ],
                      ),
                    ),
                    _doseStepBtn('+', doseFg, () => _bumpDose(1)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final p in presets.take(3))
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: TapFeedback(
                            child: Card(
                              shape: AppShape.full,
                              onPressed: () => setState(() => _dose = p),
                              fill: (_dose - p).abs() < 0.001
                                  ? doseFg
                                  : doseFg.withValues(alpha: 0.08),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Center(
                                child: Text(
                                  '${formatDose(p)} mg',
                                  style: AppTextStyle.footnote
                                      .of(context, emphasized: true)
                                      .copyWith(
                                          color: (_dose - p).abs() < 0.001
                                              ? doseBg
                                              : doseFg),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardBox(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            onTap: _pickTime,
            child: ListRow(
              leading: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cs.primaryContainer,
                ),
                child: const Text('🕐', style: TextStyle(fontSize: 20)),
              ),
              title: Text(isNow ? '现在记录' : formatTime(_timeMs)),
              subtitle: Text(isNow ? '实时当前时间 · 点击修改' : '点击修改时间'),
              trailing: const GlyphIcon(Glyphs.chevronForward),
            ),
          ),
          if (_route == 'sublingual') ...[
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('舌下吸收档位',
                      style: AppTextStyle.headline.of(context, emphasized: true)),
                  const SizedBox(height: 4),
                  Text('含服时长决定快速透黏膜吸收比例 θ',
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  SegmentedControl<int>(
                    segments: const [
                      (0, '快速·2m'),
                      (1, '随意·5m'),
                      (2, '标准·10m'),
                      (3, '严格·15m'),
                    ],
                    value: _tier,
                    onChanged: (v) => setState(() => _tier = v),
                  ),
                ],
              ),
            ),
          ],
          if (_route == 'gel') ...[
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('涂抹部位',
                      style: AppTextStyle.headline.of(context, emphasized: true)),
                  const SizedBox(height: 10),
                  SegmentedControl<String>(
                    segments: const [
                      ('arm', '手臂'),
                      ('thigh', '大腿'),
                      ('scrotal', '阴囊'),
                    ],
                    value: _gelSite,
                    onChanged: (v) => setState(() => _gelSite = v),
                  ),
                ],
              ),
            ),
          ],
          if (_route == 'patchApply') ...[
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('贴片参数',
                      style: AppTextStyle.headline.of(context, emphasized: true)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _rateCtl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(hintText: '释放速率 µg/天'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _wearCtl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(hintText: '佩戴时长 小时'),
                  ),
                ],
              ),
            ),
          ],
          if (_message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_message,
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .copyWith(color: cs.primary)),
            ),
        ],
      ),
    );
  }

  Widget _doseStepBtn(String label, Color fg, VoidCallback onTap) {
    return TapFeedback(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fg.withValues(alpha: 0.08),
          ),
          child: Text(label,
              style: AppTextStyle.title2.of(context, emphasized: true).copyWith(color: fg)),
        ),
      ),
    );
  }
}
