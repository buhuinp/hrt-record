import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';

/// Ported from Kira-HRT-Tracker's Onboarding.tsx, rebuilt with prism_ui.
class OnboardingPage extends StatefulWidget {
  final VoidCallback? onDone;
  const OnboardingPage({super.key, this.onDone});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const _steps = ['lang', 'type', 'date', 'doseDay', 'weight', 'import', 'privacy', 'bloom'];
  static const _langs = [
    ('zh', '简体中文'),
    ('zh-TW', '繁體中文'),
    ('yue', '粵語'),
    ('en', 'English'),
    ('ja', '日本語'),
    ('ko', '한국어'),
    ('tr', 'Türkçe'),
  ];

  int _index = 0;
  String _lang = 'zh';
  String _mode = 'transfem';
  final _dateCtl = TextEditingController();
  final _doseDayCtl = TextEditingController(text: '04:00');
  bool _doseDayOn = false;
  double _weight = 70;
  final _weightCtl = TextEditingController(text: '70');
  String _snack = '';

  @override
  void initState() {
    super.initState();
    final s = HrtStore.instance;
    _mode = s.mode;
    _weight = s.weightKg;
    _weightCtl.text = _weight.toStringAsFixed(_weight % 1 == 0 ? 0 : 1);
    _dateCtl.text = s.hrtStartDate;
    _doseDayOn = s.doseDayCutoff > 0;
    if (_doseDayOn) {
      _doseDayCtl.text =
          '${two(s.doseDayCutoff ~/ 60)}:${two(s.doseDayCutoff % 60)}';
    }
  }

  @override
  void dispose() {
    _dateCtl.dispose();
    _doseDayCtl.dispose();
    _weightCtl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    setState(() => _snack = msg);
  }

  Future<void> _finish() async {
    final s = HrtStore.instance;
    s.mode = _mode;
    s.weightKg = _weight;
    s.hrtStartDate = _dateCtl.text.trim();
    s.doseDayCutoff = _doseDayOn ? _parseMinutes(_doseDayCtl.text) : 0;
    await s.completeOnboarding();
    widget.onDone?.call();
  }

  int _parseMinutes(String text) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(text.trim());
    if (m == null) return 0;
    final h = int.parse(m.group(1)!).clamp(0, 23).toInt();
    final mi = int.parse(m.group(2)!).clamp(0, 59).toInt();
    return h * 60 + mi;
  }

  String _title() => switch (_steps[_index]) {
        'lang' => '欢迎来到\nHRT 血药',
        'type' => '选择 HRT 类型',
        'date' => 'HRT 开始日期',
        'doseDay' => '日界线',
        'weight' => '设置你的体重',
        'import' => '从其他软件\n导入数据',
        'privacy' => '隐私保护\n与重要声明',
        _ => '一切准备就绪',
      };

  Widget _langPanel() {
    return Column(
      children: [
        for (final (code, label) in _langs)
          CardBox(
            onTap: () => setState(() => _lang = code),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyle.headline.of(context, emphasized: true),
                  ),
                ),
                if (_lang == code)
                  GlyphIcon(Glyphs.check, color: context.colorScheme.primary),
              ],
            ),
          ),
      ],
    );
  }

  Widget _typePanel() {
    Widget tile(String value, String title, String desc) {
      final on = _mode == value;
      return CardBox(
        onTap: () => setState(() => _mode = value),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: AppTextStyle.headline.of(context, emphasized: true)),
                ),
                if (on) GlyphIcon(Glyphs.check, color: context.colorScheme.primary),
              ],
            ),
            const SizedBox(height: 6),
            Text(desc, style: AppTextStyle.footnote.of(context)),
          ],
        ),
      );
    }

    return Column(
      children: [
        tile('transfem', '女性化 HRT (MTF)', '雌激素 · 抗雄 · 孕激素/SERM · 毛发\n支持 E2 药代动力学曲线估算'),
        tile('transmasc', '男性化 HRT (FTM)', '雄激素 · 周期管理 · 毛发\n支持睾酮酯当量换算与曲线估算'),
      ],
    );
  }

  Widget _datePanel() {
    final text = _dateCtl.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _dateCtl,
          decoration: const InputDecoration(hintText: 'YYYY-MM-DD（留空表示暂不设置）'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Text(
          text.isEmpty ? '暂不设置起始日期' : '起始日期：$text',
          style: AppTextStyle.footnote.of(context),
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: '暂不设置 / 清除日期',
          onPressed: () => setState(() => _dateCtl.clear()),
        ),
      ],
    );
  }

  Widget _doseDayPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Expanded(child: Text('启用日界线')),
              Switch(
                value: _doseDayOn,
                onChanged: (v) => setState(() => _doseDayOn = v),
              ),
            ],
          ),
        ),
        if (_doseDayOn) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _doseDayCtl,
            decoration: const InputDecoration(hintText: 'HH:mm，例如 04:00'),
          ),
          const SizedBox(height: 8),
          Text(
            '不小心拖到隔天凌晨也没关系，这个时刻之前都算原来那天。',
            style: AppTextStyle.footnote.of(context),
          ),
        ],
      ],
    );
  }

  Widget _weightPanel() {
    return Column(
      children: [
        CardBox(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Text('当前体重 (kg)', style: AppTextStyle.subheadline.of(context, emphasized: true)),
              const SizedBox(height: 8),
              Text(
                _weight.toStringAsFixed(_weight % 1 == 0 ? 0 : 1),
                style: AppTextStyle.display.of(context, emphasized: true),
              ),
              Slider(
                value: _weight.clamp(30, 180).toDouble(),
                min: 30,
                max: 180,
                divisions: 300,
                label: '${_weight.toStringAsFixed(1)} kg',
                onChanged: (v) => setState(() {
                  _weight = v;
                  _weightCtl.text = v.toStringAsFixed(1);
                }),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final p in const [45.0, 55.0, 65.0, 75.0])
                    Card(
                      shape: AppShape.full,
                      isSelected: (_weight - p).abs() < 0.2,
                      fillsSelection: true,
                      onPressed: () => setState(() {
                        _weight = p;
                        _weightCtl.text = p.toStringAsFixed(0);
                      }),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Text('${p.toStringAsFixed(0)} kg'),
                    ),
                ],
              ),
            ],
          ),
        ),
        Text(
          '为什么需要体重？体重仅用于药代动力学模型估算体液分布容积。',
          style: AppTextStyle.footnote.of(context),
        ),
      ],
    );
  }

  Widget _importPanel() {
    return Column(
      children: [
        CardBox(
          onTap: () => _toast('进入应用后，可在「账户与设置 → 数据管理」中导入或合并备份记录。'),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: ListRow(
            title: const Text('立即选择备份文件导入'),
            subtitle: const Text('兼容 Kira · Oyama · Transmtf · Featherline 导出的 JSON 与 CSV 格式'),
            trailing: const GlyphIcon(Glyphs.chevronForward),
          ),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: const ListRow(
            title: Text('稍后在哪里导入？'),
            subtitle: Text('进入应用后，可在「账户与设置 → 数据管理」中导入或合并备份记录。'),
          ),
        ),
      ],
    );
  }

  Widget _privacyPanel() {
    return Column(
      children: [
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: const ListRow(
            title: Text('本机保存与账号同步'),
            subtitle: Text('记录默认保存在本机；登录 Kira 账号后可跨设备同步，账号服务器仅存储账号与加密记录。'),
          ),
        ),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: const ListRow(
            title: Text('非医疗器械声明'),
            subtitle: Text('本软件提供的药代动力学曲线与校准数值仅作个人记录参考，不是医疗器械，亦不构成任何医疗诊断或处方建议。请遵医嘱定期复查。'),
          ),
        ),
      ],
    );
  }

  Widget _bloomPanel() {
    return Column(
      children: [
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(
            children: const [
              SizedBox(height: 14, width: 180, child: ColoredBox(color: Color(0xFF5BCEFA))),
              SizedBox(height: 14, width: 180, child: ColoredBox(color: Color(0xFFF5A9B8))),
              SizedBox(height: 14, width: 180, child: ColoredBox(color: Color(0xFFFFFFFF))),
              SizedBox(height: 14, width: 180, child: ColoredBox(color: Color(0xFFF5A9B8))),
              SizedBox(height: 14, width: 180, child: ColoredBox(color: Color(0xFF5BCEFA))),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '愿我们被世界温柔以待，自由而灿烂地绽放',
          textAlign: TextAlign.center,
          style: AppTextStyle.title3.of(context, emphasized: true),
        ),
        const SizedBox(height: 10),
        Text('HRT 血药', style: AppTextStyle.footnote.of(context)),
      ],
    );
  }

  Widget _panel() => switch (_steps[_index]) {
        'lang' => _langPanel(),
        'type' => _typePanel(),
        'date' => _datePanel(),
        'doseDay' => _doseDayPanel(),
        'weight' => _weightPanel(),
        'import' => _importPanel(),
        'privacy' => _privacyPanel(),
        _ => _bloomPanel(),
      };

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final isLast = _index == _steps.length - 1;
    return Surface(
      color: cs.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            children: [
              Row(
                children: [
                  if (_index > 0)
                    RoundActionButton(
                      glyph: Glyphs.chevronBack,
                      onPressed: () => setState(() => _index--),
                    )
                  else
                    const SizedBox(width: 44, height: 44),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      children: [
                        for (var i = 0; i < _steps.length; i++)
                          Expanded(
                            child: Container(
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? cs.primary
                                    : i < _index
                                        ? cs.primary.withValues(alpha: 0.45)
                                        : cs.outlineVariant,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${_index + 1} / ${_steps.length}', style: AppTextStyle.caption1.of(context)),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 18, bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title(),
                        style: AppTextStyle.title1.of(context, emphasized: true),
                      ),
                      const SizedBox(height: 8),
                      if (_steps[_index] == 'lang')
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            '记录 HRT 用药与化验，估算激素曲线。数据保存在本机，可选择登录账号同步。',
                            style: AppTextStyle.body.of(context).copyWith(color: cs.onSurfaceVariant),
                          ),
                        ),
                      if (_snack.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(_snack, style: AppTextStyle.footnote.of(context).copyWith(color: cs.primary)),
                        ),
                      _panel(),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  if (!isLast)
                    Expanded(
                      child: TapFeedback(
                        child: TextButton(
                          onPressed: _finish,
                          child: const Text('跳过'),
                        ),
                      ),
                    ),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: isLast ? '进入 HRT 血药' : '下一步',
                      onPressed: () {
                        if (isLast) {
                          _finish();
                        } else {
                          setState(() => _index++);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
