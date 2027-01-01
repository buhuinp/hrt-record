import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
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
  void _change(void Function(AppThemeSettings t) fn, {bool save = true}) {
    final store = HrtStore.instance;
    fn(store.theme);
    setState(() {});
    store.updateThemeLive(store.theme);
    if (save) store.save();
  }

  Widget _sectionTitle(String text) {
    final cs = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(text,
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(color: cs.onSurfaceVariant)),
    );
  }

  Widget _optionList(List<(String, String)> options, String value, ValueChanged<String> onChanged) {
    final cs = context.colorScheme;
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(
        children: [
          for (final (v, label) in options)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(v),
              child: ListRow(
                title: Text(label),
                trailing: value == v
                    ? GlyphIcon(Glyphs.check, color: cs.primary)
                    : const SizedBox(width: 24),
              ),
            ),
        ],
      ),
    );
  }

  Widget _rowValue(String title, String value, VoidCallback onTap) {
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      onTap: onTap,
      child: ListRow(
        title: Text(title),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: AppTextStyle.subheadline.of(context)),
            const SizedBox(width: 6),
            const GlyphIcon(Glyphs.chevronForward, size: 18),
          ],
        ),
      ),
    );
  }

  Future<void> _pickColor() async {
    final ctl = TextEditingController();
    final v = await showFloatingDialog<String>(
      context: context,
      child: AlertDialog(
        title: '自定义主题色',
        hasFields: true,
        child: TextField(
          controller: ctl,
          decoration: const InputDecoration(hintText: '#RRGGBB'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(ctl.text),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (v == null) return;
    var raw = v.trim().replaceAll('#', '');
    if (raw.length == 6) raw = 'FF$raw';
    final color = int.tryParse(raw, radix: 16);
    if (color != null) _change((t) => t.seedColor = color);
  }

  Future<void> _pickStyle() async {
    final t = HrtStore.instance.theme;
    final v = await showFloatingDialog<String>(
      context: context,
      child: AlertDialog(
        title: '配色风格',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (v, label) in const [
              ('vivid', '鲜明'),
              ('tinted', '着色'),
              ('soft', '柔和'),
              ('monochrome', '单色'),
            ])
              CardBox(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                onTap: () => Navigator.of(context).pop(v),
                child: ListRow(
                  title: Text(label),
                  trailing: t.colorStyle == v
                      ? GlyphIcon(Glyphs.check, color: context.colorScheme.primary)
                      : const SizedBox(width: 24),
                ),
              ),
          ],
        ),
      ),
    );
    if (v != null) _change((x) => x.colorStyle = v);
  }

  void _openFonts() {
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (ctx, _, __) => HrtPage(
        title: '字体',
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: RoundActionButton(
            glyph: Glyphs.chevronBack,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ),
        body: const FontSettingsPage(),
      ),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    final t = store.theme;
    final cs = context.colorScheme;
    const presetColors = [
      0xFF007AFF, 0xFF7C5CBF, 0xFFD946EF, 0xFFFF2D55, 0xFFFF3B30,
      0xFFFF9500, 0xFFFFCC00, 0xFF34C759, 0xFF8E8E93,
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, context.contentTopPadding, 16, context.bottomInset + 32),
      children: [
        CardBox(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Container(
              width: 150,
              height: 190,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 70, height: 8, decoration: BoxDecoration(color: cs.onSurface, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 8),
                  Container(width: 100, height: 6, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: Container(height: 34, decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(10)))),
                      const SizedBox(width: 6),
                      Container(width: 34, height: 34, decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(height: 28, decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(8))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(width: 26, height: 26, decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Expanded(child: Container(height: 6, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(3)))),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (var i = 0; i < 4; i++)
                        Container(width: 8, height: 8, decoration: BoxDecoration(color: i == 0 ? cs.primary : cs.outlineVariant, shape: BoxShape.circle)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        _sectionTitle('主题模式'),
        _optionList(const [('system', '自动'), ('light', '浅色'), ('dark', '深色')],
            t.themeMode, (v) => _change((x) => x.themeMode = v)),
        _sectionTitle('纯黑模式'),
        _optionList(const [('standard', '标准'), ('pure', '纯黑')],
            t.pureBlack ? 'pure' : 'standard',
            (v) => _change((x) => x.pureBlack = v == 'pure')),
        _sectionTitle('主题色彩'),
        CardBox(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final c in presetColors)
                TapFeedback(
                  child: GestureDetector(
                    onTap: () => _change((x) => x.seedColor = c),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: t.seedColor == c ? cs.onSurface : cs.outlineVariant,
                          width: t.seedColor == c ? 3 : 1,
                        ),
                      ),
                      child: t.seedColor == c
                          ? const GlyphIcon(Glyphs.check, color: Color(0xFFFFFFFF), size: 20)
                          : null,
                    ),
                  ),
                ),
              TapFeedback(
                child: GestureDetector(
                  onTap: _pickColor,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cs.surfaceContainerHigh,
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: const Center(child: Text('+', style: TextStyle(fontSize: 22))),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _rowValue('配色风格', switch (t.colorStyle) {
          'vivid' => '鲜明',
          'tinted' => '着色',
          'monochrome' => '单色',
          _ => '柔和',
        }, _pickStyle),
        _sectionTitle('底栏'),
        _optionList(const [('floating', '悬浮'), ('fixed', '固定')],
            t.navStyle, (v) => _change((x) => x.navStyle = v)),
        _sectionTitle('选项卡动画'),
        _optionList(const [('slide', '滑动'), ('fade', '淡入')],
            t.tabAnimation, (v) => _change((x) => x.tabAnimation = v)),
        _sectionTitle('液态玻璃'),
        _optionList(const [('none', '无'), ('standard', '标准'), ('ultra', '极致')],
            t.glassMode, (v) => _change((x) => x.glassMode = v)),
        _sectionTitle('字体'),
        _rowValue('字体', t.fontFamily.isEmpty ? '默认' : t.fontFamily, _openFonts),
        _sectionTitle('文本缩放'),
        SegmentedControl<String>(
          segments: const [('system', '跟随系统'), ('custom', '自定义')],
          value: t.textScaleMode,
          onChanged: (v) => _change((x) => x.textScaleMode = v),
        ),
        if (t.textScaleMode == 'custom') ...[
          const SizedBox(height: 10),
          CardBox(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Aa'),
                    const Spacer(),
                    Text('${(t.textScale * 100).round()}%',
                        style: AppTextStyle.footnote.of(context, emphasized: true)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('应用内的文字将以这个大小显示',
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: cs.onSurfaceVariant)),
                Slider(
                  value: t.textScale.clamp(0.85, 1.4).toDouble(),
                  min: 0.85,
                  max: 1.4,
                  divisions: 11,
                  onChanged: (v) => _change((x) => x.textScale = v, save: false),
                  onChangeEnd: (_) => store.save(),
                ),
                Row(
                  children: [
                    for (final (label, v) in const [
                      ('无', 0.9),
                      ('标准', 1.0),
                      ('极致', 1.15),
                    ])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: TapFeedback(
                            child: Card(
                              shape: AppShape.full,
                              onPressed: () => _change((x) => x.textScale = v),
                              fill: (t.textScale - v).abs() < 0.01
                                  ? cs.primary
                                  : cs.surfaceContainerHigh,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Center(
                                child: Text(label,
                                    style: AppTextStyle.footnote
                                        .of(context, emphasized: true)
                                        .copyWith(
                                            color: (t.textScale - v).abs() < 0.01
                                                ? cs.onPrimary
                                                : cs.onSurface)),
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
        ],
        const SizedBox(height: 10),
        AppCollapsible(
          title: '液态玻璃高级参数',
          value: '点击展开',
          child: Column(
            children: [
              for (final item in [
                ('模糊 blur', t.glass.blur, 0.0, 20.0, (double v) => t.glass.blur = v),
                ('折射 refraction', t.glass.refraction, 0.0, 150.0, (double v) => t.glass.refraction = v),
                ('倒角 bevel', t.glass.bevel, 0.0, 50.0, (double v) => t.glass.bevel = v),
                ('饱和度 saturation', t.glass.saturation, 0.5, 4.0, (double v) => t.glass.saturation = v),
                ('亮度 brightness', t.glass.brightness, 0.7, 1.5, (double v) => t.glass.brightness = v),
                ('色散 dispersion', t.glass.dispersion, 0.0, 40.0, (double v) => t.glass.dispersion = v),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(item.$1, style: AppTextStyle.footnote.of(context))),
                          Text((item.$2 as double).toStringAsFixed(2),
                              style: AppTextStyle.caption1.of(context)),
                        ],
                      ),
                      Slider(
                        value: (item.$2 as double).clamp(item.$3, item.$4).toDouble(),
                        min: item.$3,
                        max: item.$4,
                        onChanged: (v) => _change((x) {
                          final f = item.$5;
                          f(v);
                        }, save: false),
                        onChangeEnd: (_) => store.save(),
                      ),
                    ],
                  ),
                ),
              PrimaryButton(
                label: '调到极致',
                onPressed: () => _change((x) => x.glass.applyExtreme()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '主题设置会实时生效并保存。',
          style: AppTextStyle.caption1.of(context).copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class FontSettingsPage extends StatefulWidget {
  const FontSettingsPage({super.key});

  @override
  State<FontSettingsPage> createState() => _FontSettingsPageState();
}

class _FontSettingsPageState extends State<FontSettingsPage> {
  static const _fonts = [
    '', 'casual', 'cursive', 'monospace', 'op-sans-en', 'osans-solid-digits',
    'roboto-flex', 'sans-serif', 'sans-serif-condensed', 'SANS-SERIF-SMALLCAPS',
    'serif', 'serif-monospace', 'Source Sans Pro', 'system-ui',
  ];
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    final cs = context.colorScheme;
    final list = _fonts
        .where((f) => _query.isEmpty || (f.isEmpty ? '默认' : f).toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, context.contentTopPadding, 16, context.bottomInset + 32),
      children: [
        CardBox(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(hintText: '搜索字体'),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
        ),
        SectionTitle('已安装字体'),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Column(
            children: [
              for (final f in list)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    store.theme.fontFamily = f;
                    store.updateThemeLive(store.theme);
                    store.save();
                    Navigator.of(context).pop();
                  },
                  child: ListRow(
                    title: Text(
                      f.isEmpty ? '默认' : f,
                      style: AppTextStyle.headline.of(context).copyWith(
                        fontFamily: f.isEmpty ? null : f,
                      ),
                    ),
                    trailing: store.theme.fontFamily == f
                        ? GlyphIcon(Glyphs.check, color: cs.primary)
                        : const SizedBox(width: 24),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
