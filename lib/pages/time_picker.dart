import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../ui.dart';

Future<int?> showDoseTimePicker(BuildContext context, {int? initialMs}) {
  return Navigator.of(context).push<int>(PageRouteBuilder(
    pageBuilder: (_, __, ___) => TimePickerPage(initialMs: initialMs),
    transitionsBuilder: (_, anim, __, child) =>
        FadeTransition(opacity: anim, child: child),
  ));
}

class TimePickerPage extends StatefulWidget {
  final int? initialMs;
  const TimePickerPage({super.key, this.initialMs});

  @override
  State<TimePickerPage> createState() => _TimePickerPageState();
}

class _TimePickerPageState extends State<TimePickerPage> {
  late DateTime _selected;
  late DateTime _viewMonth;

  @override
  void initState() {
    super.initState();
    _selected = DateTime.fromMillisecondsSinceEpoch(
        widget.initialMs ?? DateTime.now().millisecondsSinceEpoch);
    _viewMonth = DateTime(_selected.year, _selected.month, 1);
  }

  void _setNow() {
    final now = DateTime.now();
    setState(() {
      _selected = now;
      _viewMonth = DateTime(now.year, now.month, 1);
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      _viewMonth = DateTime(_viewMonth.year, _viewMonth.month + delta, 1);
    });
  }

  void _shiftTime(int minutes) {
    setState(() {
      _selected = _selected.add(Duration(minutes: minutes));
      _viewMonth = DateTime(_selected.year, _selected.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final daysInMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
    final firstOffset = DateTime(_viewMonth.year, _viewMonth.month, 1).weekday % 7;
    final cells = <int?>[
      for (var i = 0; i < firstOffset; i++) null,
      for (var d = 1; d <= daysInMonth; d++) d,
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return HrtPage(
      title: '选择给药时间',
      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: RoundActionButton(
          glyph: Glyphs.chevronBack,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: FilledButton(
            onPressed: _setNow,
            child: const Text('恢复现在'),
          ),
        ),
      ],
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, context.contentTopPadding, 16, context.bottomInset + 24),
        children: [
          CardBox(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    _smallStep(Glyphs.chevronBack, () => _shiftMonth(-1)),
                    const Expanded(
                      child: Center(child: Text('选择日期')),
                    ),
                    _smallStep(Glyphs.chevronForward, () => _shiftMonth(1)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _dateBox('年', _viewMonth.year.toString().padLeft(4, '0')),
                    const SizedBox(width: 8),
                    _dateBox('月', _viewMonth.month.toString().padLeft(2, '0')),
                    const SizedBox(width: 8),
                    _dateBox('日', _selected.day.toString().padLeft(2, '0')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final w in const ['日', '一', '二', '三', '四', '五', '六'])
                      Expanded(
                        child: Center(
                          child: Text(
                            w,
                            style: AppTextStyle.caption1.of(context).copyWith(
                                color: cs.onSurfaceVariant),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.15,
                  children: [
                    for (final d in cells)
                      d == null
                          ? const SizedBox.shrink()
                          : GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() {
                                _selected = DateTime(_viewMonth.year,
                                    _viewMonth.month, d, _selected.hour, _selected.minute);
                              }),
                              child: Center(
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: (_selected.year == _viewMonth.year &&
                                            _selected.month == _viewMonth.month &&
                                            _selected.day == d)
                                        ? cs.primary
                                        : null,
                                  ),
                                  child: Text(
                                    '$d',
                                    style: AppTextStyle.subheadline.of(context, emphasized: true).copyWith(
                                        color: (_selected.year == _viewMonth.year &&
                                                _selected.month == _viewMonth.month &&
                                                _selected.day == d)
                                            ? cs.onPrimary
                                            : cs.onSurface),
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('具体时刻（24小时制）',
                    style: AppTextStyle.footnote.of(context, emphasized: true)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _timeColumn(_selected.hour, (delta) => _shiftTime(delta * 60)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(':',
                          style: AppTextStyle.title1.of(context, emphasized: true)),
                    ),
                    _timeColumn(_selected.minute, _shiftTime),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: '✓ 确认时间',
            onPressed: () => Navigator.of(context).pop(_selected.millisecondsSinceEpoch),
          ),
        ],
      ),
    );
  }

  Widget _smallStep(Glyph glyph, VoidCallback onTap) {
    return TapFeedback(
      child: Card(
        shape: AppShape.full,
        onPressed: onTap,
        padding: const EdgeInsets.all(10),
        child: GlyphIcon(glyph),
      ),
    );
  }

  Widget _dateBox(String label, String value) {
    final cs = context.colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyle.caption1.of(context).copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 4),
          Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(value, style: AppTextStyle.title2.of(context, emphasized: true)),
          ),
        ],
      ),
    );
  }

  Widget _timeColumn(int value, ValueChanged<int> onStep) {
    final cs = context.colorScheme;
    return Column(
      children: [
        TapFeedback(
          child: Card(
            shape: AppShape.full,
            onPressed: () => onStep(1),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 6),
            child: const Text('+'),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 96,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            value.toString().padLeft(2, '0'),
            style: AppTextStyle.title1.of(context, emphasized: true).copyWith(
                color: cs.onPrimaryContainer),
          ),
        ),
        const SizedBox(height: 8),
        TapFeedback(
          child: Card(
            shape: AppShape.full,
            onPressed: () => onStep(-1),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 6),
            child: const Text('-'),
          ),
        ),
      ],
    );
  }
}
