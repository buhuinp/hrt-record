import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';

Future<void> showAddDose(BuildContext context) {
  return showFormSheet<void>(
    context: context,
    builder: (_) => const AddDoseSheet(),
  );
}

class AddDoseSheet extends StatefulWidget {
  const AddDoseSheet({super.key});

  @override
  State<AddDoseSheet> createState() => _AddDoseSheetState();
}

class _AddDoseSheetState extends State<AddDoseSheet> {
  final _doseCtl = TextEditingController();
  final _timeCtl = TextEditingController();
  final _customCtl = TextEditingController();
  final _rateCtl = TextEditingController(text: '50');
  final _wearCtl = TextEditingController(text: '84');

  late String _mode;
  late String _ester;
  late String _route;
  int _tier = 2;
  String _gelSite = 'arm';
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final store = HrtStore.instance;
    _mode = store.mode;
    _ester = _mode == 'transfem' ? 'E2' : 'T';
    _route = routesForEster(_ester).first;
    _timeCtl.text = formatTime(DateTime.now().millisecondsSinceEpoch);
  }

  @override
  void dispose() {
    _doseCtl.dispose();
    _timeCtl.dispose();
    _customCtl.dispose();
    _rateCtl.dispose();
    _wearCtl.dispose();
    super.dispose();
  }

  void _pickMode(String m) {
    setState(() {
      _mode = m;
      _ester = m == 'transfem' ? 'E2' : 'T';
      _route = routesForEster(_ester).first;
    });
  }

  void _pickEster(String e) {
    setState(() {
      _ester = e;
      final routes = routesForEster(e);
      if (!routes.contains(_route)) _route = routes.first;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final dose = double.tryParse(_doseCtl.text.trim()) ?? 0;
    if (_route != 'patchRemove' && dose <= 0) {
      setState(() => _error = '请输入大于 0 的剂量');
      return;
    }
    if (dose > 10000) {
      setState(() => _error = '剂量过大（最多 10000 mg）');
      return;
    }
    int timeMs;
    try {
      timeMs = parseDateTimeText(_timeCtl.text);
    } catch (e) {
      setState(() => _error = e.toString());
      return;
    }
    final extras = <String, dynamic>{};
    if (_route == 'sublingual') extras['sublingualTier'] = _tier;
    if (_route == 'gel') extras['gelSite'] = _gelSite;
    if (_route == 'patchApply') {
      final rate = double.tryParse(_rateCtl.text.trim());
      final wear = double.tryParse(_wearCtl.text.trim());
      if (rate != null && rate > 0) extras['releaseRateUGPerDay'] = rate;
      if (wear != null && wear > 0) extras['patchWearH'] = wear;
    }
    _saving = true;
    final store = HrtStore.instance;
    store.addDose(DoseEvent(
      id: newId(),
      mode: _mode,
      ester: _ester,
      route: _route,
      doseMG: dose,
      timeMs: timeMs,
      extras: extras,
      customName: _ester == 'CUSTOM' ? _customCtl.text.trim() : null,
    ));
    if (store.mode != _mode) {
      await store.setMode(_mode);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Widget _choice(String label, bool selected, VoidCallback onTap) {
    final cs = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 8),
      child: Card(
        shape: AppShape.full,
        isSelected: selected,
        fillsSelection: true,
        onPressed: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(
          label,
          style: AppTextStyle.subheadline.of(context, emphasized: true).copyWith(
                color: selected ? cs.onPrimary : cs.onSurface,
              ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: AppTextStyle.footnote
            .of(context, emphasized: true)
            .copyWith(color: context.colorScheme.onSurfaceVariant),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final esters = _mode == 'transfem' ? kTransfemEsters : kTransmascEsters;
    final routes = routesForEster(_ester);
    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      duration: const Duration(milliseconds: 150),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '记录用药',
                      style: AppTextStyle.title2
                          .of(context, emphasized: true)
                          .copyWith(color: cs.onSurface),
                    ),
                  ),
                  TapFeedback(
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const GlyphIcon(Glyphs.close),
                    ),
                  ),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      SegmentedControl<String>(
                        segments: const [
                          ('transfem', '雌二醇'),
                          ('transmasc', '睾酮'),
                        ],
                        value: _mode,
                        onChanged: _pickMode,
                      ),
                      _label('药物'),
                      Wrap(
                        children: [
                          for (final e in esters)
                            _choice(esterLabel(e), _ester == e, () => _pickEster(e)),
                        ],
                      ),
                      if (_ester == 'CUSTOM') ...[
                        _label('自定义药物名称'),
                        TextField(
                          controller: _customCtl,
                          decoration: const InputDecoration(hintText: '例如：非那雄胺'),
                        ),
                      ],
                      _label('给药途径'),
                      Wrap(
                        children: [
                          for (final r in routes)
                            _choice(routeLabel(r), _route == r, () => setState(() => _route = r)),
                        ],
                      ),
                      if (_route != 'patchRemove') ...[
                        _label('剂量（mg）'),
                        TextField(
                          controller: _doseCtl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(hintText: '例如 2'),
                        ),
                      ],
                      if (_route == 'sublingual') ...[
                        _label('舌下含服时间'),
                        SegmentedControl<int>(
                          segments: const [
                            (0, '2分钟'),
                            (1, '5分钟'),
                            (2, '10分钟'),
                            (3, '15分钟'),
                          ],
                          value: _tier,
                          onChanged: (v) => setState(() => _tier = v),
                        ),
                      ],
                      if (_route == 'gel') ...[
                        _label('涂抹部位'),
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
                      if (_route == 'patchApply') ...[
                        _label('释放速率（µg/天）'),
                        TextField(
                          controller: _rateCtl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(hintText: '例如 50'),
                        ),
                        _label('计划佩戴时长（小时）'),
                        TextField(
                          controller: _wearCtl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(hintText: '例如 84'),
                        ),
                      ],
                      _label('时间（YYYY-MM-DD HH:mm）'),
                      TextField(
                        controller: _timeCtl,
                        decoration: const InputDecoration(hintText: '2027-01-01 08:00'),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            _error!,
                            style: AppTextStyle.footnote
                                .of(context)
                                .copyWith(color: cs.error),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              PrimaryButton(label: _saving ? '已保存' : '保存记录', onPressed: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
