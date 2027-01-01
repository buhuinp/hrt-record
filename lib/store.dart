import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'pk.dart';
import 'theme_settings.dart';

const String kDefaultServer = 'https://api.kiramyao.com/hrt';

class HrtStore extends ChangeNotifier {
  HrtStore._();
  static final HrtStore instance = HrtStore._();

  bool loaded = false;
  List<DoseEvent> doses = [];
  List<LabResult> labs = [];
  List<DoseTemplate> templates = [];
  PkParams pk = PkParams();
  List<MedPlan> plans = [];
  Map<String, double> supplies = {};
  String language = 'zh';
  double weightKg = 70;
  String mode = 'transfem';
  AppThemeSettings theme = AppThemeSettings();
  bool onboarded = false;
  String hrtStartDate = '';
  int doseDayCutoff = 0;
  String serverUrl = kDefaultServer;
  String? token;
  String? username;
  String syncMessage = '';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final rawDoses = prefs.getString('doses');
      if (rawDoses != null) {
        final list = jsonDecode(rawDoses) as List;
        doses = list
            .whereType<Map>()
            .map((e) => DoseEvent.fromJson(e.cast<String, dynamic>()))
            .toList();
      }
      final rawLabs = prefs.getString('labs');
      if (rawLabs != null) {
        final list = jsonDecode(rawLabs) as List;
        labs = list
            .whereType<Map>()
            .map((e) => LabResult.fromJson(e.cast<String, dynamic>()))
            .toList();
      }
      final rawTemplates = prefs.getString('templates');
      if (rawTemplates != null) {
        final list = jsonDecode(rawTemplates) as List;
        templates = list
            .whereType<Map>()
            .map((e) => DoseTemplate.fromJson(e.cast<String, dynamic>()))
            .toList();
      }
      if (templates.isEmpty) {
        templates = [
          DoseTemplate(id: 'tpl-e2', mode: 'transfem', ester: 'E2', route: 'oral', doseMG: 1),
          DoseTemplate(id: 'tpl-spiro', mode: 'transfem', ester: 'SPIRO', route: 'oral', doseMG: 20),
        ];
      }
      final rawPk = prefs.getString('pkParams');
      pk = PkParams.fromJson(
        rawPk == null ? null : (jsonDecode(rawPk) as Map).cast<String, dynamic>(),
      );
      final rawPlans = prefs.getString('plans');
      if (rawPlans != null) {
        final list = jsonDecode(rawPlans) as List;
        plans = list
            .whereType<Map>()
            .map((e) => MedPlan.fromJson(e.cast<String, dynamic>()))
            .toList();
      }
      final rawSupplies = prefs.getString('supplies');
      if (rawSupplies != null) {
        final map = jsonDecode(rawSupplies) as Map;
        supplies = map.map((k, v) => MapEntry(k.toString(), (v as num).toDouble()));
      }
      language = prefs.getString('language') ?? 'zh';
      weightKg = prefs.getDouble('weightKg') ?? 70;
      mode = prefs.getString('mode') ?? 'transfem';
      final rawTheme = prefs.getString('theme');
      theme = AppThemeSettings.fromJson(
        rawTheme == null ? null : (jsonDecode(rawTheme) as Map).cast<String, dynamic>(),
      );
      if ((prefs.getBool('themeBlueMigrated') ?? false) == false && theme.seedColor == 0xFF7C5CBF) {
        theme.seedColor = 0xFF007AFF;
        theme.colorStyle = 'vivid';
      }
      onboarded = prefs.getBool('onboarded') ?? false;
      hrtStartDate = prefs.getString('hrtStartDate') ?? '';
      doseDayCutoff = prefs.getInt('doseDayCutoff') ?? 0;
      serverUrl = prefs.getString('serverUrl') ?? kDefaultServer;
      token = prefs.getString('token');
      username = prefs.getString('username');
    } catch (_) {
      // keep defaults on corrupt storage
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('doses', jsonEncode(doses.map((e) => e.toJson()).toList()));
    await prefs.setString('labs', jsonEncode(labs.map((e) => e.toJson()).toList()));
    await prefs.setString('templates', jsonEncode(templates.map((e) => e.toJson()).toList()));
    await prefs.setString('pkParams', jsonEncode(pk.toJson()));
    await prefs.setString('plans', jsonEncode(plans.map((e) => e.toJson()).toList()));
    await prefs.setString('supplies', jsonEncode(supplies));
    await prefs.setString('language', language);
    await prefs.setBool('themeBlueMigrated', true);
    await prefs.setDouble('weightKg', weightKg);
    await prefs.setString('mode', mode);
    await prefs.setString('theme', jsonEncode(theme.toJson()));
    await prefs.setBool('onboarded', onboarded);
    await prefs.setString('hrtStartDate', hrtStartDate);
    await prefs.setInt('doseDayCutoff', doseDayCutoff);
    await prefs.setString('serverUrl', serverUrl);
    if (token != null) {
      await prefs.setString('token', token!);
    } else {
      await prefs.remove('token');
    }
    if (username != null) {
      await prefs.setString('username', username!);
    } else {
      await prefs.remove('username');
    }
  }

  Future<void> save() async {
    await _persist();
    notifyListeners();
  }

  void addDose(DoseEvent d) {
    doses.add(d);
    doses.sort((a, b) => b.timeMs.compareTo(a.timeMs));
    final left = supplies[d.ester];
    if (left != null && d.route != 'patchRemove') {
      supplies[d.ester] = (left - d.doseMG).clamp(0, double.infinity).toDouble();
    }
    save();
  }

  void addPlan(MedPlan p) {
    plans.add(p);
    save();
  }

  void removePlan(String id) {
    plans.removeWhere((e) => e.id == id);
    save();
  }

  Future<void> setSupply(String ester, double mg) async {
    if (mg <= 0) {
      supplies.remove(ester);
    } else {
      supplies[ester] = mg;
    }
    await save();
  }

  Future<void> setLanguage(String code) async {
    language = code;
    await save();
  }

  void removeDose(String id) {
    doses.removeWhere((e) => e.id == id);
    save();
    _deleteRemote('dose:${mode}:$id');
  }

  void addLab(LabResult l) {
    labs.add(l);
    labs.sort((a, b) => b.timeMs.compareTo(a.timeMs));
    save();
  }

  void removeLab(String id) {
    labs.removeWhere((e) => e.id == id);
    save();
    _deleteRemote('lab:${mode}:$id');
  }

  Future<void> setMode(String m) async {
    mode = m;
    await save();
  }

  Future<void> setWeight(double w) async {
    weightKg = w.clamp(20, 400).toDouble();
    await save();
  }

  Future<void> setThemeMode(String m) async {
    theme.themeMode = m;
    await save();
  }

  void updateThemeLive(AppThemeSettings t) {
    theme = t;
    notifyListeners();
  }

  Future<void> setThemeSettings(AppThemeSettings t) async {
    theme = t;
    await save();
  }

  Future<void> completeOnboarding() async {
    onboarded = true;
    await save();
  }

  Future<void> setHrtStartDate(String v) async {
    hrtStartDate = v;
    await save();
  }

  void updatePkLive(PkParams p) {
    pk = p;
    notifyListeners();
  }

  Future<void> setDoseDayCutoff(int minutes) async {
    doseDayCutoff = minutes;
    await save();
  }

  void addTemplate(DoseTemplate t) {
    templates.removeWhere((e) =>
        e.mode == t.mode && e.ester == t.ester && e.route == t.route &&
        (e.doseMG - t.doseMG).abs() < 0.001);
    templates.insert(0, t);
    if (templates.length > 10) templates = templates.sublist(0, 10);
    save();
  }

  void removeTemplate(String id) {
    templates.removeWhere((e) => e.id == id);
    save();
  }

  Future<void> setServerUrl(String url) async {
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    serverUrl = u.isEmpty ? kDefaultServer : u;
    await save();
  }

  Map<String, String> get _authHeaders => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        'X-Kira-Client': 'HRTRecord/1.0 (Android)',
      };

  Future<String?> _authCall(String path, Map<String, dynamic> body) async {
    try {
      final res = await http
          .post(
            Uri.parse('$serverUrl$path'),
            headers: {'Content-Type': 'application/json', 'X-Kira-Client': 'HRTRecord/1.0 (Android)'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        token = data['token']?.toString();
        username = data['username']?.toString() ?? username;
        await save();
        return null;
      }
      return (data['message'] ?? data['error'] ?? '请求失败 (${res.statusCode})').toString();
    } catch (e) {
      return '网络错误：$e';
    }
  }

  Future<String?> login(String user, String pass) {
    return _authCall('/auth/login', {
      'username': user.trim(),
      'password': pass,
      'persistent': true,
    });
  }

  Future<String?> register(String user, String pass) {
    return _authCall('/auth/register', {
      'username': user.trim(),
      'password': pass,
      'persistent': true,
    });
  }

  Future<void> logout() async {
    final t = token;
    token = null;
    username = null;
    syncMessage = '';
    await save();
    if (t != null) {
      try {
        await http.post(
          Uri.parse('$serverUrl/auth/logout'),
          headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $t'},
          body: '{}',
        ).timeout(const Duration(seconds: 10));
      } catch (_) {}
    }
  }

  Future<void> _deleteRemote(String recordId) async {
    if (token == null) return;
    try {
      await http.delete(
        Uri.parse('$serverUrl/api/records/${Uri.encodeComponent(recordId)}'),
        headers: _authHeaders,
      ).timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<String?> sync() async {
    if (token == null) return '请先登录账号';
    syncMessage = '同步中…';
    notifyListeners();
    try {
      // 1. Read remote records.
      final getRes = await http
          .get(Uri.parse('$serverUrl/api/records?limit=1000'), headers: _authHeaders)
          .timeout(const Duration(seconds: 30));
      if (getRes.statusCode == 401) {
        syncMessage = '登录已失效，请重新登录';
        notifyListeners();
        return '登录已失效，请重新登录';
      }
      if (getRes.statusCode < 200 || getRes.statusCode >= 300) {
        syncMessage = '读取云端失败 (${getRes.statusCode})';
        notifyListeners();
        return syncMessage;
      }
      final body = jsonDecode(utf8.decode(getRes.bodyBytes)) as Map<String, dynamic>;
      final remote = (body['records'] as List? ?? const []);
      final localDoseById = {for (final d in doses) d.id: d};
      final localLabById = {for (final l in labs) l.id: l};
      var changed = false;
      for (final row in remote.whereType<Map>()) {
        final id = (row['id'] ?? '').toString();
        final raw = row['data'];
        if (raw is! Map) continue;
        final data = raw.cast<String, dynamic>();
        final parts = id.split(':');
        final modeHint = parts.length >= 2 ? parts[1] : null;
        final idHint = parts.length >= 3 ? parts.sublist(2).join(':') : null;
        if (id.startsWith('dose:')) {
          final d = DoseEvent.fromJson(data, modeHint: modeHint, idHint: idHint);
          if (d.id.isEmpty) continue;
          final old = localDoseById[d.id];
          if (old == null || d.updatedAt > old.updatedAt || (d.updatedAt == old.updatedAt && d.timeMs != old.timeMs)) {
            doses.removeWhere((e) => e.id == d.id);
            doses.add(d);
            localDoseById[d.id] = d;
            changed = true;
          }
        } else if (id.startsWith('lab:')) {
          final l = LabResult.fromJson(data, modeHint: modeHint, idHint: idHint);
          if (l.id.isEmpty) continue;
          final old = localLabById[l.id];
          if (old == null || l.updatedAt > old.updatedAt || (l.updatedAt == old.updatedAt && l.timeMs != old.timeMs)) {
            labs.removeWhere((e) => e.id == l.id);
            labs.add(l);
            localLabById[l.id] = l;
            changed = true;
          }
        }
      }
      doses.sort((a, b) => b.timeMs.compareTo(a.timeMs));
      labs.sort((a, b) => b.timeMs.compareTo(a.timeMs));

      // 2. Push all local records.
      final records = <Map<String, dynamic>>[
        for (final d in doses)
          {
            'id': 'dose:${d.mode}:${d.id}',
            'takenAt': d.timeMs,
            'category': 'dose',
            'data': d.toJson(),
          },
        for (final l in labs)
          {
            'id': 'lab:${l.mode}:${l.id}',
            'takenAt': l.timeMs,
            'category': 'lab',
            'data': l.toJson(),
          },
      ];
      for (var i = 0; i < records.length; i += 200) {
        final chunk = records.sublist(i, i + 200 > records.length ? records.length : i + 200);
        final res = await http
            .post(
              Uri.parse('$serverUrl/api/records/batch'),
              headers: _authHeaders,
              body: jsonEncode({'records': chunk, 'echoState': false}),
            )
            .timeout(const Duration(seconds: 30));
        if (res.statusCode < 200 || res.statusCode >= 300) {
          syncMessage = '上传失败 (${res.statusCode})';
          notifyListeners();
          return syncMessage;
        }
      }
      if (changed) await _persist();
      syncMessage = '同步完成：${doses.length} 条用药，${labs.length} 条化验';
      notifyListeners();
      return null;
    } catch (e) {
      syncMessage = '同步失败：$e';
      notifyListeners();
      return syncMessage;
    }
  }
}
