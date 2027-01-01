import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:prism_ui/prism_ui.dart';

import '../store.dart';
import '../ui.dart';

const String kRepoUrl = 'https://github.com/buhuinp/Kira-HRT-Tracker';
const String kAppVersion = '1.3.0';

class UpdatePage extends StatefulWidget {
  const UpdatePage({super.key});

  @override
  State<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends State<UpdatePage> {
  bool _loading = false;
  String? _error;
  String? _tag;
  String? _name;
  String? _body;
  String? _url;
  List<String> _assets = [];

  Future<void> _check() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await http.get(
        Uri.parse('https://api.github.com/repos/buhuinp/Kira-HRT-Tracker/releases/latest'),
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'HRTRecord/$kAppVersion',
        },
      ).timeout(const Duration(seconds: 20));
      if (res.statusCode == 404) {
        setState(() {
          _loading = false;
          _error = '仓库暂无 Release 发布';
          _tag = null;
        });
        return;
      }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        setState(() {
          _loading = false;
          _error = '检查更新失败 (${res.statusCode})';
        });
        return;
      }
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final assets = (data['assets'] as List? ?? const [])
          .whereType<Map>()
          .map((a) => (a['browser_download_url'] ?? '').toString())
          .where((s) => s.isNotEmpty)
          .toList();
      setState(() {
        _loading = false;
        _tag = (data['tag_name'] ?? '').toString();
        _name = (data['name'] ?? '').toString();
        _body = (data['body'] ?? '').toString();
        _url = (data['html_url'] ?? '').toString();
        _assets = assets;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = '网络错误：$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final latest = (_tag ?? '').replaceFirst(RegExp(r'^v'), '');
    final hasNew = latest.isNotEmpty && latest != kAppVersion;
    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, context.contentTopPadding, 16, context.bottomInset + 32),
      children: [
        CardBox(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('当前版本 v$kAppVersion',
                  style: AppTextStyle.title3.of(context, emphasized: true)),
              const SizedBox(height: 6),
              Text('检查更新来源：buhuinp/Kira-HRT-Tracker',
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: cs.onSurfaceVariant)),
              const SizedBox(height: 14),
              PrimaryButton(
                label: _loading ? '检查中…' : '检查更新',
                onPressed: _loading ? null : _check,
              ),
            ],
          ),
        ),
        if (_error != null)
          CardBox(
            child: Text(_error!,
                style: AppTextStyle.body.of(context).copyWith(color: cs.error)),
          ),
        if (_tag != null) ...[
          CardBox(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(_name?.isNotEmpty == true ? _name! : _tag!,
                          style: AppTextStyle.headline.of(context, emphasized: true)),
                    ),
                    Text(hasNew ? '有新版本' : '已是最新',
                        style: AppTextStyle.footnote
                            .of(context, emphasized: true)
                            .copyWith(color: hasNew ? cs.primary : cs.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(height: 8),
                Text('最新版本：$_tag', style: AppTextStyle.body.of(context)),
                if ((_body ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(_body!.trim(), style: AppTextStyle.footnote.of(context)),
                ],
              ],
            ),
          ),
          if (_url != null && _url!.isNotEmpty)
            CopyRow(title: 'Release 页面', value: _url!, subtitle: '点击复制链接'),
          for (final a in _assets) CopyRow(title: '下载附件', value: a, subtitle: '点击复制下载链接'),
        ],
        CopyRow(title: '我的仓库', value: kRepoUrl, subtitle: '点击复制仓库地址'),
      ],
    );
  }
}
