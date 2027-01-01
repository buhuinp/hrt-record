import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';

Future<void> showAddLab(BuildContext context) {
  return showFormSheet<void>(
    context: context,
    builder: (_) => const AddLabSheet(),
  );
}

class LabsPage extends StatelessWidget {
  const LabsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final cs = context.colorScheme;
        final list = store.labs.where((l) => l.mode == store.mode).toList();
        return ListView(
          padding: EdgeInsets.fromLTRB(16, context.contentTopPadding, 16, context.bottomInset + 24),
          children: [
            PrimaryButton(
              label: '＋ 记录化验结果',
              onPressed: () => showAddLab(context),
            ),
            const SizedBox(height: 10),
            if (list.isEmpty)
              CardBox(
                child: Text(
                  '暂无化验结果。记录后可在复查时对照估算曲线。',
                  style: AppTextStyle.body.of(context).copyWith(color: cs.onSurfaceVariant),
                ),
              )
            else
              for (final l in list)
                CardBox(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: ListRow(
                    title: Text('${l.analyte == 'E2' ? '雌二醇 E2' : '睾酮 T'}  ${l.value.toStringAsFixed(2)} ${l.unit}'),
                    subtitle: Text(formatTime(l.timeMs)),
                    trailing: TapFeedback(
                      child: IconButton(
                        onPressed: () => store.removeLab(l.id),
                        icon: const GlyphIcon(Glyphs.close),
                      ),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class AddLabSheet extends StatefulWidget {
  const AddLabSheet({super.key});

  @override
  State<AddLabSheet> createState() => _AddLabSheetState();
}

class _AddLabSheetState extends State<AddLabSheet> {
  final _valueCtl = TextEditingController();
  final _timeCtl = TextEditingController(text: formatTime(DateTime.now().millisecondsSinceEpoch));
  String _analyte = 'E2';
  String _unit = 'pg/ml';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _valueCtl.dispose();
    _timeCtl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final v = double.tryParse(_valueCtl.text.trim());
    if (v == null || v <= 0) {
      setState(() => _error = '请输入有效的化验数值');
      return;
    }
    int timeMs;
    try {
      timeMs = parseDateTimeText(_timeCtl.text);
    } catch (e) {
      setState(() => _error = e.toString());
      return;
    }
    _saving = true;
    final store = HrtStore.instance;
    store.addLab(LabResult(
      id: newId(),
      mode: store.mode,
      analyte: _analyte,
      value: v,
      unit: _unit,
      timeMs: timeMs,
    ));
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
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
                      '记录化验结果',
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
              const SizedBox(height: 10),
              SegmentedControl<String>(
                segments: const [('E2', '雌二醇 E2'), ('T', '睾酮 T')],
                value: _analyte,
                onChanged: (v) => setState(() {
                  _analyte = v;
                  _unit = v == 'E2' ? 'pg/ml' : 'ng/dl';
                }),
              ),
              const SizedBox(height: 12),
              SegmentedControl<String>(
                segments: _analyte == 'E2'
                    ? const [('pg/ml', 'pg/mL'), ('pmol/l', 'pmol/L')]
                    : const [('ng/dl', 'ng/dL'), ('nmol/l', 'nmol/L')],
                value: _unit,
                onChanged: (v) => setState(() => _unit = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _valueCtl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: '化验数值'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _timeCtl,
                decoration: const InputDecoration(hintText: 'YYYY-MM-DD HH:mm'),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, style: AppTextStyle.footnote.of(context).copyWith(color: cs.error)),
                ),
              const SizedBox(height: 16),
              PrimaryButton(label: _saving ? '已保存' : '保存化验结果', onPressed: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
