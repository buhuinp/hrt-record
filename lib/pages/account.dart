import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'components_page.dart';
import 'onboarding.dart';
import 'pk_settings.dart';
import 'settings_pages.dart';
import 'update_page.dart';
import 'theme_settings.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _userCtl = TextEditingController();
  final _passCtl = TextEditingController();
  final _weightCtl = TextEditingController();
  bool _busy = false;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _weightCtl.text = formatWeight(HrtStore.instance.weightKg);
  }

  @override
  void dispose() {
    _userCtl.dispose();
    _passCtl.dispose();
    _weightCtl.dispose();
    super.dispose();
  }

  void _pushSub(BuildContext context, String title, Widget body) {
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (ctx, _, __) => HrtPage(
        title: title,
        actions: [
          RoundActionButton(
            glyph: Glyphs.chevronBack,
            tooltip: '返回',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
        body: body,
      ),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
    ));
  }

  Future<void> _auth({required bool register}) async {
    final user = _userCtl.text.trim();
    final pass = _passCtl.text;
    if (user.isEmpty || pass.isEmpty) {
      setState(() => _authError = '请输入用户名和密码');
      return;
    }
    setState(() {
      _busy = true;
      _authError = null;
    });
    final store = HrtStore.instance;
    final err = register ? await store.register(user, pass) : await store.login(user, pass);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _authError = err;
    });
    if (err == null) {
      _passCtl.clear();
      await store.sync();
    }
  }

  Future<void> _sync() async {
    setState(() => _busy = true);
    await HrtStore.instance.sync();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final cs = context.colorScheme;
        final loggedIn = store.token != null;
        return ListView(
          padding: EdgeInsets.fromLTRB(16, context.contentTopPadding, 16, context.bottomInset + MediaQuery.viewInsetsOf(context).bottom + 32),
          children: [
            CardBox(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loggedIn ? '已登录：${store.username ?? ''}' : 'Kira 账号',
                    style: AppTextStyle.title3
                        .of(context, emphasized: true)
                        .copyWith(color: cs.onSurface),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    loggedIn
                        ? '记录会同步到账号服务器，跨设备共用同一份数据。'
                        : '使用 Kira 账号服务器登录或注册，可跨设备同步用药与化验记录。',
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: cs.onSurfaceVariant),
                  ),
                  if (!loggedIn) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _userCtl,
                      decoration: const InputDecoration(hintText: '用户名'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passCtl,
                      obscureText: true,
                      decoration: const InputDecoration(hintText: '密码'),
                    ),
                    if (_authError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          _authError!,
                          style: AppTextStyle.footnote.of(context).copyWith(color: cs.error),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: _busy ? '请稍候…' : '登录',
                            onPressed: _busy ? null : () => _auth(register: false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SecondaryButton(
                            label: '注册',
                            onPressed: _busy ? null : () => _auth(register: true),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: _busy ? '同步中…' : '立即同步',
                            onPressed: _busy ? null : _sync,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SecondaryButton(
                            label: '退出登录',
                            onPressed: _busy ? null : () => store.logout(),
                          ),
                        ),
                      ],
                    ),
                    if (store.syncMessage.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          store.syncMessage,
                          style: AppTextStyle.footnote
                              .of(context)
                              .copyWith(color: cs.onSurfaceVariant),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            SectionTitle('设置'),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '主题设置', const ThemeSettingsPage()),
              child: const ListRow(
                title: Text('主题设置'),
                subtitle: Text('颜色、外观模式、液态玻璃参数'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '用药方案', const PlanSettingsPage()),
              child: const ListRow(
                title: Text('用药方案'),
                subtitle: Text('每日用药时间与一键记录'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '药品库存', const SuppliesPage()),
              child: const ListRow(
                title: Text('药品库存'),
                subtitle: Text('记录剩余药量，用药自动扣减'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '血药模型参数', const PkSettingsPage()),
              child: const ListRow(
                title: Text('血药模型参数'),
                subtitle: Text('清除率、生物利用度与校准参数'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '分享与备份', const SharePage()),
              child: const ListRow(
                title: Text('分享与备份'),
                subtitle: Text('复制用药摘要与完整 JSON 备份'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '组件与功能', const ComponentsPage()),
              child: const ListRow(
                title: Text('组件与功能'),
                subtitle: Text('Kira 移植组件、数据导入导出'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '检查更新', const UpdatePage()),
              child: const ListRow(
                title: Text('检查更新'),
                subtitle: Text('从 buhuinp/Kira-HRT-Tracker 获取最新版本'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '语言', const LanguagePage()),
              child: const ListRow(
                title: Text('语言'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () => _pushSub(context, '关于', const AboutPage()),
              child: const ListRow(
                title: Text('关于与许可'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              onTap: () {
                final nav = Navigator.of(context);
                _pushSub(
                  context,
                  '新用户引导',
                  OnboardingPage(onDone: () => nav.pop()),
                );
              },
              child: const ListRow(
                title: Text('重看新用户引导'),
                trailing: GlyphIcon(Glyphs.chevronForward),
              ),
            ),
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '体重（kg）',
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _weightCtl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(hintText: '70'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      TapFeedback(
                        child: FilledButton(
                          onPressed: () {
                            final w = double.tryParse(_weightCtl.text.trim().replaceAll(',', '.'));
                            if (w != null) {
                              store.setWeight(w);
                              _weightCtl.text = formatWeight(w.clamp(20, 400).toDouble());
                            }
                          },
                          child: const Text('保存'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '数据保存在本机；登录后通过 Kira 账号服务器同步。',
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '本应用提供的血药浓度仅为模型估算，不是医疗建议。',
              textAlign: TextAlign.center,
              style: AppTextStyle.caption1.of(context).copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        );
      },
    );
  }
}
