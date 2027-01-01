import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import '../store.dart';
import '../theme_settings.dart';
import '../ui.dart';

class ThemeSettingsPage extends StatefulWidget {
  const ThemeSettingsPage({super.key});

  @override
  State<ThemeSettingsPage> createState() => _ThemeSettingsPageState();
}

class _ThemeSettingsPageState extends State<ThemeSettingsPage> {
  final _hexCtl = TextEditingController();

  @override
  void dispose() {
    _hexCtl.dispose();
    super.dispose();
  }

  void _change(void Function(AppThemeSettings t) fn, {bool save = true}) {
    final store = HrtStore.instance;
    fn(store.theme);
    setState(() {});
    store.updateThemeLive(store.theme);
    if (save) store.save();
  }

  Widget _sliderRow(String label, double value, double min, double max,
      ValueChanged<double> onChanged, {int digits = 2}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: AppTextStyle.footnote.of(context))),
              Text(value.toStringAsFixed(digits), style: AppTextStyle.caption1.of(context)),
            ],
          ),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            onChanged: onChanged,
            onChangeEnd: (_) => HrtStore.instance.save(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    final t = store.theme;
    final cs = context.colorScheme;
    final presetColors = const [
      0xFF7C5CBF, 0xFF007AFF, 0xFF34C759, 0xFFFF9500, 0xFFFF2D55,
      0xFF5856D6, 0xFF00C7BE, 0xFF8E8E93,
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(16, context.contentTopPadding, 16, context.bottomInset + 24),
      children: [
        SectionTitle('主题与颜色'),
        CardBox(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('强调色', style: AppTextStyle.footnote.of(context, emphasized: true)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in presetColors)
                    TapFeedback(
                      child: GestureDetector(
                        onTap: () => _change((x) => x.seedColor = c),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Color(c),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: t.seedColor == c ? cs.onSurface : cs.outlineVariant,
                              width: t.seedColor == c ? 3 : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _hexCtl,
                      decoration: const InputDecoration(hintText: '自定义颜色 #7C5CBF'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      var raw = _hexCtl.text.trim().replaceAll('#', '');
                      if (raw.length == 6) raw = 'FF$raw';
                      final v = int.tryParse(raw, radix: 16);
                      if (v != null) _change((x) => x.seedColor = v);
                    },
                    child: const Text('应用'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('配色风格', style: AppTextStyle.footnote.of(context, emphasized: true)),
              const SizedBox(height: 8),
              SegmentedControl<String>(
                segments: const [
                  ('vivid', '鲜明'),
                  ('tinted', '着色'),
                  ('soft', '柔和'),
                  ('monochrome', '单色'),
                ],
                value: t.colorStyle,
                onChanged: (v) => _change((x) => x.colorStyle = v),
              ),
              const SizedBox(height: 14),
              Text('外观模式', style: AppTextStyle.footnote.of(context, emphasized: true)),
              const SizedBox(height: 8),
              SegmentedControl<String>(
                segments: const [
                  ('system', '跟随系统'),
                  ('light', '浅色'),
                  ('dark', '深色'),
                ],
                value: t.themeMode,
                onChanged: (v) => _change((x) => x.themeMode = v),
              ),
              const SizedBox(height: 14),
              Text('文字缩放 ${t.textScale.toStringAsFixed(2)}×',
                  style: AppTextStyle.footnote.of(context, emphasized: true)),
              Slider(
                value: t.textScale.clamp(0.85, 1.4).toDouble(),
                min: 0.85,
                max: 1.4,
                divisions: 11,
                onChanged: (v) => _change((x) => x.textScale = v, save: false),
                onChangeEnd: (_) => store.save(),
              ),
            ],
          ),
        ),
        SectionTitle('液态玻璃'),
        CardBox(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('启用液态玻璃')),
                  Switch(
                    value: t.glassEnabled,
                    onChanged: (v) => _change((x) => x.glassEnabled = v),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SegmentedControl<String>(
                segments: const [
                  ('standard', '标准'),
                  ('ultra', '极致折射'),
                ],
                value: t.glassQuality,
                onChanged: (v) => _change((x) => x.glassQuality = v),
              ),
              const SizedBox(height: 12),
              Container(
                height: 92,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [cs.primary, cs.tertiary, cs.secondary],
                  ),
                ),
                padding: const EdgeInsets.all(10),
                child: LiquidGlass(
                  style: t.glass.toStyle(cs),
                  borderRadius: BorderRadius.circular(18),
                  child: Center(
                    child: Text(
                      '液态玻璃预览',
                      style: AppTextStyle.headline
                          .of(context, emphasized: true)
                          .copyWith(color: cs.onSurface),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: '调到极致',
                onPressed: () => _change((x) => x.glass.applyExtreme()),
              ),
              const SizedBox(height: 8),
              Text(
                '可调参数：模糊、雾化、折射、倒角、饱和度、亮度、边缘光、色散、对比度、发丝线等。',
                style: AppTextStyle.caption1.of(context).copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
        AppCollapsible(
          title: '液态玻璃高级参数',
          value: '点击展开',
          initiallyOpen: true,
          child: Column(
            children: [
              _sliderRow('模糊 blur', t.glass.blur, 0, 20, (v) => _change((x) => x.glass.blur = v, save: false)),
              _sliderRow('雾化 haze', t.glass.haze, 0, 1, (v) => _change((x) => x.glass.haze = v, save: false)),
              _sliderRow('雾化模糊 hazeBlur', t.glass.hazeBlur, 0, 40, (v) => _change((x) => x.glass.hazeBlur = v, save: false)),
              _sliderRow('折射 refraction', t.glass.refraction, 0, 150, (v) => _change((x) => x.glass.refraction = v, save: false)),
              _sliderRow('倒角 bevel', t.glass.bevel, 0, 50, (v) => _change((x) => x.glass.bevel = v, save: false)),
              _sliderRow('饱和度 saturation', t.glass.saturation, 0.5, 4, (v) => _change((x) => x.glass.saturation = v, save: false)),
              _sliderRow('亮度 brightness', t.glass.brightness, 0.7, 1.5, (v) => _change((x) => x.glass.brightness = v, save: false)),
              _sliderRow('边缘光 rim', t.glass.rim, 0, 1.5, (v) => _change((x) => x.glass.rim = v, save: false)),
              _sliderRow('边缘宽度 rimWidth', t.glass.rimWidth, 0, 3, (v) => _change((x) => x.glass.rimWidth = v, save: false)),
              _sliderRow('边缘拖尾 rimTail', t.glass.rimTail, 0, 1, (v) => _change((x) => x.glass.rimTail = v, save: false)),
              _sliderRow('边缘焦点 rimFocus', t.glass.rimFocus, 0, 2, (v) => _change((x) => x.glass.rimFocus = v, save: false)),
              _sliderRow('边缘增益 rimAdded', t.glass.rimAdded, 0, 1.2, (v) => _change((x) => x.glass.rimAdded = v, save: false)),
              _sliderRow('色散 dispersion', t.glass.dispersion, 0, 40, (v) => _change((x) => x.glass.dispersion = v, save: false)),
              _sliderRow('底部阴影 endShade', t.glass.endShade, 0, 0.5, (v) => _change((x) => x.glass.endShade = v, save: false)),
              _sliderRow('对比度 contrast', t.glass.contrast, -1, 1, (v) => _change((x) => x.glass.contrast = v, save: false)),
              _sliderRow('边缘模糊 rimBlur', t.glass.rimBlur, 0, 6, (v) => _change((x) => x.glass.rimBlur = v, save: false)),
              _sliderRow('发丝线 hairline', t.glass.hairline, 0, 1.2, (v) => _change((x) => x.glass.hairline = v, save: false)),
              _sliderRow('底色透明度 tintAlpha', t.glass.tintAlpha, 0, 1, (v) => _change((x) => x.glass.tintAlpha = v, save: false)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '以上参数会实时作用于液态玻璃预览与全局玻璃质量设置。',
          style: AppTextStyle.caption1.of(context).copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}
