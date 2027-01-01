import 'dart:convert';

class EsterInfo {
  final String code;
  final String name;
  final double mw;
  const EsterInfo(this.code, this.name, this.mw);
}

const Map<String, EsterInfo> kEsters = {
  'E2': EsterInfo('E2', '雌二醇 (E2)', 272.38),
  'EB': EsterInfo('EB', '苯甲酸雌二醇 (EB)', 376.5),
  'EV': EsterInfo('EV', '戊酸雌二醇 (EV)', 356.5),
  'EC': EsterInfo('EC', '环戊丙酸雌二醇 (EC)', 396.58),
  'EN': EsterInfo('EN', '庚酸雌二醇 (EN)', 384.56),
  'EU': EsterInfo('EU', '十一酸雌二醇 (EU)', 440.66),
  'CPA': EsterInfo('CPA', '醋酸环丙孕酮 (CPA)', 416.94),
  'SPIRO': EsterInfo('SPIRO', '螺内酯', 416.57),
  'BICA': EsterInfo('BICA', '比卡鲁胺', 430.37),
  'P4': EsterInfo('P4', '黄体酮', 314.46),
  'ANA': EsterInfo('ANA', '阿那曲唑', 293.37),
  'LET': EsterInfo('LET', '来曲唑', 285.3),
  'EXE': EsterInfo('EXE', '依西美坦', 296.4),
  'MPA': EsterInfo('MPA', '醋酸甲羟孕酮', 386.52),
  'LEUP': EsterInfo('LEUP', '亮丙瑞林', 1209.42),
  'TRIP': EsterInfo('TRIP', '曲普瑞林', 1311.45),
  'RLX': EsterInfo('RLX', '雷洛昔芬', 473.58),
  'CUSTOM': EsterInfo('CUSTOM', '自定义药物', 1),
  'T': EsterInfo('T', '睾酮', 288.42),
  'TC': EsterInfo('TC', '环戊丙酸睾酮 (TC)', 412.6),
  'TE': EsterInfo('TE', '庚酸睾酮 (TE)', 400.59),
  'TU': EsterInfo('TU', '十一酸睾酮 (TU)', 456.7),
};

const Set<String> kEstrogenEsters = {'E2', 'EB', 'EV', 'EC', 'EN', 'EU'};
const Set<String> kTestosteroneEsters = {'T', 'TC', 'TE', 'TU'};
const Set<String> kUnmodelled = {'MPA', 'RLX', 'CUSTOM'};

const List<String> kTransfemEsters = [
  'E2', 'EV', 'EB', 'EC', 'EN', 'EU', 'CPA', 'SPIRO', 'BICA', 'P4',
  'ANA', 'LET', 'EXE', 'LEUP', 'TRIP', 'MPA', 'RLX', 'CUSTOM',
];
const List<String> kTransmascEsters = [
  'T', 'TC', 'TE', 'TU', 'ANA', 'LET', 'EXE', 'LEUP', 'TRIP', 'CUSTOM',
];

const Map<String, String> kRouteLabels = {
  'injection': '注射',
  'oral': '口服',
  'sublingual': '舌下',
  'gel': '凝胶',
  'patchApply': '贴片贴上',
  'patchRemove': '贴片取下',
  'nasal': '鼻喷',
  'sc': '皮下注射',
  'pellet': '植入',
};

List<String> routesForEster(String ester) {
  if (kEstrogenEsters.contains(ester)) {
    return ['injection', 'oral', 'sublingual', 'gel', 'patchApply', 'patchRemove'];
  }
  if (ester == 'T') return ['gel', 'patchApply', 'patchRemove'];
  if (kTestosteroneEsters.contains(ester)) {
    return ['injection', 'sc', 'oral', 'patchApply', 'patchRemove'];
  }
  if (ester == 'LEUP' || ester == 'TRIP') return ['injection'];
  return ['oral'];
}

String esterLabel(String code) => kEsters[code]?.name ?? code;
String routeLabel(String route) => kRouteLabels[route] ?? route;

String two(int n) => n.toString().padLeft(2, '0');

String formatTime(int ms, {bool withDate = true}) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final hm = '${two(d.hour)}:${two(d.minute)}';
  if (!withDate) return hm;
  return '${d.year}-${two(d.month)}-${two(d.day)} $hm';
}

String formatDate(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

int parseDateTimeText(String text) {
  final t = text.trim().replaceAll('T', ' ').replaceAll('/', '-');
  final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})(?:\s+(\d{1,2}):(\d{2}))?$').firstMatch(t);
  if (m == null) throw const FormatException('时间格式应为 YYYY-MM-DD HH:mm');
  final d = DateTime(
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3)!),
    int.parse(m.group(4) ?? '0'),
    int.parse(m.group(5) ?? '0'),
  );
  return d.millisecondsSinceEpoch;
}

class DoseEvent {
  String id;
  String mode;
  String ester;
  String route;
  double doseMG;
  int timeMs;
  Map<String, dynamic> extras;
  String? customName;
  int updatedAt;

  DoseEvent({
    required this.id,
    required this.mode,
    required this.ester,
    required this.route,
    required this.doseMG,
    required this.timeMs,
    Map<String, dynamic>? extras,
    this.customName,
    int? updatedAt,
  }) : extras = extras ?? {},
       updatedAt = updatedAt ?? DateTime.now().millisecondsSinceEpoch;

  double get timeH => timeMs / 3600000.0;

  String get title {
    if (ester == 'CUSTOM' && (customName ?? '').trim().isNotEmpty) {
      return customName!.trim();
    }
    return esterLabel(ester);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mode': mode,
        'ester': ester,
        'route': route,
        'doseMG': doseMG,
        'timeMs': timeMs,
        'extras': extras,
        if (customName != null) 'customName': customName,
        'updatedAt': updatedAt,
      };

  factory DoseEvent.fromJson(Map<String, dynamic> j) {
    final rawExtras = j['extras'];
    return DoseEvent(
      id: (j['id'] ?? '').toString(),
      mode: (j['mode'] ?? 'transfem').toString(),
      ester: (j['ester'] ?? 'E2').toString(),
      route: (j['route'] ?? 'oral').toString(),
      doseMG: (j['doseMG'] as num?)?.toDouble() ?? 0,
      timeMs: (j['timeMs'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      extras: rawExtras is Map
          ? rawExtras.map((k, v) => MapEntry(k.toString(), v))
          : <String, dynamic>{},
      customName: j['customName']?.toString(),
      updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }
}

class LabResult {
  String id;
  String mode;
  String analyte;
  double value;
  String unit;
  int timeMs;
  int updatedAt;

  LabResult({
    required this.id,
    required this.mode,
    required this.analyte,
    required this.value,
    required this.unit,
    required this.timeMs,
    int? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toJson() => {
        'id': id,
        'mode': mode,
        'analyte': analyte,
        'value': value,
        'unit': unit,
        'timeMs': timeMs,
        'updatedAt': updatedAt,
      };

  factory LabResult.fromJson(Map<String, dynamic> j) => LabResult(
        id: (j['id'] ?? '').toString(),
        mode: (j['mode'] ?? 'transfem').toString(),
        analyte: (j['analyte'] ?? 'E2').toString(),
        value: (j['value'] as num?)?.toDouble() ?? 0,
        unit: (j['unit'] ?? 'pg/ml').toString(),
        timeMs: (j['timeMs'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
      );

  double get valuePgMlOrNgDl {
    if (analyte == 'E2') {
      return unit == 'pmol/l' ? value * 0.27238 : value;
    }
    return unit == 'nmol/l' ? value * 28.842 : value;
  }
}

String newId() {
  final now = DateTime.now().microsecondsSinceEpoch;
  return '$now-${(now % 100000).abs()}';
}

String encodeJsonList(List<Map<String, dynamic>> list) => jsonEncode(list);
