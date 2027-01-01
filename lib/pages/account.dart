import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import '../models.dart';
import '../store.dart';
import '../ui.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _userCtl = TextEditingController();
  final _passCtl = TextEditingController();
  final _serverCtl = TextEditingController();
  final _weightCtl = TextEditingController();
  bool _busy = false;
  bool _serverInit = false;
  bool _weightInit = false;
  String? _authError;

  @override
  void dispose() {
    _userCtl.dispose();
    _passCtl.dispose();
    _serverCtl.dispose();
    _weightCtl.dispose();
    super.dispose();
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
    await store.setServerUrl(_serverCtl.text);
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
        if (!_serverInit) {
          _serverCtl.text = store.serverUrl;
          _serverInit = true;
        }
        if (!_weightInit) {
          _weightCtl.text = store.weightKg.toStringAsFixed(0);
          _weightInit = true;
        }
        final cs = context.colorScheme;
        final loggedIn = store.token != null;
        return ListView(
          padding: EdgeInsets.fromLTRB(16, context.contentTopPadding, 16, context.bottomInset + 24),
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
                  const SizedBox(height: 12),
                  TextField(
                    controller: _serverCtl,
                    decoration: const InputDecoration(hintText: '账号服务器地址'),
                  ),
                  if (!loggedIn) ...[
                    const SizedBox(height: 10),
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
                          child: FilledButton(
                            onPressed: _busy ? null : () => _auth(register: false),
                            child: Text(_busy ? '请稍候…' : '登录'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _busy ? null : () => _auth(register: true),
                            child: const Text('注册'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: _busy ? null : _sync,
                            child: Text(_busy ? '同步中…' : '立即同步'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () async {
                                    await store.logout();
                                  },
                            child: const Text('退出登录'),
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
                      FilledButton(
                        onPressed: () {
                          final w = double.tryParse(_weightCtl.text.trim());
                          if (w != null) store.setWeight(w);
                        },
                        child: const Text('保存'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '外观',
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  SegmentedControl<String>(
                    segments: const [
                      ('system', '跟随系统'),
                      ('light', '浅色'),
                      ('dark', '深色'),
                    ],
                    value: store.themeMode,
                    onChanged: (v) => store.setThemeMode(v),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '数据保存在本机；登录后可通过 Kira 账号服务器同步。',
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
