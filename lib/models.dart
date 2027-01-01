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
  'BICAL': EsterInfo('BICAL', '比卡鲁胺 (BICAL)', 430.37),
  'FIN': EsterInfo('FIN', '非那雄胺 (Finasteride)', 372.55),
  'DUT': EsterInfo('DUT', '度他雄胺 (Dutasteride)', 528.5),
  'NET': EsterInfo('NET', '炔诺酮', 298.42),
  'GNRH': EsterInfo('GNRH', 'GnRH 类似物', 1209.42),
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
  'E2', 'EV', 'EB', 'EC', 'EN', 'EU', 'CPA', 'SPIRO', 'BICAL', 'P4',
  'ANA', 'LET', 'EXE', 'LEUP', 'TRIP', 'MPA', 'RLX', 'NET', 'FIN', 'DUT',
  'GNRH', 'CUSTOM',
];
const List<String> kTransmascEsters = [
  'T', 'TC', 'TE', 'TU', 'ANA', 'LET', 'EXE', 'LEUP', 'TRIP', 'FIN', 'DUT', 'CUSTOM',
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
  if (ester == 'LEUP' || ester == 'TRIP' || ester == 'GNRH') return ['injection'];
  if (ester == 'T') return ['gel', 'patchApply', 'patchRemove', 'oral', 'nasal', 'sc', 'pellet'];
  return ['oral'];
}

String esterLabel(String code) => kEsters[code]?.name ?? code;
String routeLabel(String route) => kRouteLabels[route] ?? route;

String formatWeight(double w) =>
    w % 1 == 0 ? w.toStringAsFixed(0) : w.toStringAsFixed(1);

/// Kira-style medication categories used by the dose form and history filters.
String categoryOfEster(String ester) {
  if (const {'E2', 'EB', 'EV', 'EC', 'EN', 'EU'}.contains(ester)) return 'estrogen';
  if (const {'CPA', 'SPIRO', 'BICA', 'BICAL', 'LEUP', 'TRIP', 'GNRH'}.contains(ester)) return 'anti';
  if (const {'FIN', 'DUT'}.contains(ester)) return 'hair';
  if (const {'T', 'TC', 'TE', 'TU'}.contains(ester)) return 'testosterone';
  return 'adjunct';
}

const Map<String, String> kCategoryLabels = {
  'estrogen': '雌激素',
  'anti': '抗雄',
  'adjunct': '辅助用药',
  'hair': '毛发',
  'testosterone': '睾酮',
};

List<String> estersInCategory(String mode, String category) {
  final all = mode == 'transfem' ? kTransfemEsters : kTransmascEsters;
  return all.where((e) => categoryOfEster(e) == category).toList();
}

double defaultDoseFor(String ester) {
  const doses = <String, double>{
    'E2': 2, 'EB': 2, 'EV': 2, 'EC': 2, 'EN': 2, 'EU': 2,
    'CPA': 12.5, 'SPIRO': 20, 'BICA': 50, 'BICAL': 50,
    'P4': 100, 'MPA': 5, 'RLX': 60, 'NET': 5,
    'ANA': 1, 'LET': 2.5, 'EXE': 25,
    'LEUP': 3.75, 'TRIP': 3.75, 'GNRH': 3.75,
    'FIN': 1, 'DUT': 0.5,
    'T': 50, 'TC': 100, 'TE': 100, 'TU': 1000,
    'CUSTOM': 1,
  };
  return doses[ester] ?? 1;
}

List<double> dosePresetsFor(String ester) {
  const presets = <String, List<double>>{
    'E2': [1, 2, 4], 'EB': [1, 2, 4], 'EV': [1, 2, 4], 'EC': [1, 2, 4],
    'EN': [1, 2, 4], 'EU': [1, 2, 4],
    'CPA': [6.25, 12.5, 25], 'SPIRO': [20, 40, 100], 'BICA': [25, 50, 100],
    'BICAL': [25, 50, 100], 'P4': [100, 200], 'MPA': [2.5, 5, 10],
    'RLX': [60], 'NET': [5], 'ANA': [1], 'LET': [2.5], 'EXE': [25],
    'LEUP': [3.75, 11.25], 'TRIP': [3.75], 'GNRH': [3.75],
    'FIN': [1, 5], 'DUT': [0.5],
    'T': [25, 50, 75], 'TC': [50, 100, 200], 'TE': [50, 100, 200], 'TU': [750, 1000],
    'CUSTOM': [1, 2, 5],
  };
  return presets[ester] ?? [1, 2, 5];
}

double doseStepFor(String ester) {
  final p = dosePresetsFor(ester);
  if (p.length >= 2) {
    final d = (p[1] - p[0]).abs();
    if (d >= 0.25) return d;
  }
  final d = defaultDoseFor(ester);
  return d >= 10 ? 1 : (d >= 1 ? 0.5 : 0.25);
}

String formatDose(double v) {
  if (v % 1 == 0) return v.toStringAsFixed(0);
  final s = v.toStringAsFixed(2);
  return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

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

int parseEventTimeMs(Map<String, dynamic> j, {int? fallback}) {
  final ms = j['timeMs'] ?? j['takenAt'] ?? j['timestamp_utc_ms'];
  if (ms is num) return ms.toInt();
  final h = j['timeH'];
  if (h is num) return (h.toDouble() * 3600000).round();
  return fallback ?? DateTime.now().millisecondsSinceEpoch;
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
        'timeH': timeH,
        'extras': extras,
        if (customName != null) 'customName': customName,
        'updatedAt': updatedAt,
      };

  factory DoseEvent.fromJson(Map<String, dynamic> j, {String? modeHint, String? idHint}) {
    final rawExtras = j['extras'];
    return DoseEvent(
      id: (j['id'] ?? idHint ?? '').toString(),
      mode: (j['mode'] ?? modeHint ?? 'transfem').toString(),
      ester: (j['ester'] ?? 'E2').toString(),
      route: (j['route'] ?? 'oral').toString(),
      doseMG: (j['doseMG'] as num?)?.toDouble() ?? 0,
      timeMs: parseEventTimeMs(j),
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
        'concValue': value,
        'unit': unit,
        'timeMs': timeMs,
        'timeH': timeMs / 3600000.0,
        'updatedAt': updatedAt,
      };

  factory LabResult.fromJson(Map<String, dynamic> j, {String? modeHint, String? idHint}) {
    final unit = (j['unit'] ?? 'pg/ml').toString();
    final inferred = (unit == 'pg/ml' || unit == 'pmol/l') ? 'E2' : 'T';
    return LabResult(
      id: (j['id'] ?? idHint ?? '').toString(),
      mode: (j['mode'] ?? modeHint ?? 'transfem').toString(),
      analyte: (j['analyte'] ?? inferred).toString(),
      value: ((j['value'] ?? j['concValue']) as num?)?.toDouble() ?? 0,
      unit: unit,
      timeMs: parseEventTimeMs(j),
      updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }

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


class DoseTemplate {
  String id;
  String mode;
  String ester;
  String route;
  double doseMG;
  Map<String, dynamic> extras;
  String? customName;

  DoseTemplate({
    required this.id,
    required this.mode,
    required this.ester,
    required this.route,
    required this.doseMG,
    Map<String, dynamic>? extras,
    this.customName,
  }) : extras = extras ?? {};

  String get label {
    final name = ester == 'CUSTOM' && (customName ?? '').isNotEmpty
        ? customName!
        : esterLabel(ester);
    return '$name · ${formatDose(doseMG)} mg';
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'mode': mode, 'ester': ester, 'route': route,
        'doseMG': doseMG, 'extras': extras,
        if (customName != null) 'customName': customName,
      };

  factory DoseTemplate.fromJson(Map<String, dynamic> j) => DoseTemplate(
        id: (j['id'] ?? newId()).toString(),
        mode: (j['mode'] ?? 'transfem').toString(),
        ester: (j['ester'] ?? 'E2').toString(),
        route: (j['route'] ?? 'oral').toString(),
        doseMG: (j['doseMG'] as num?)?.toDouble() ?? 1,
        extras: j['extras'] is Map
            ? (j['extras'] as Map).map((k, v) => MapEntry(k.toString(), v))
            : {},
        customName: j['customName']?.toString(),
      );
}


class MedPlan {
  String id;
  String mode;
  String ester;
  String route;
  double doseMG;
  List<String> times;

  MedPlan({
    required this.id,
    required this.mode,
    required this.ester,
    required this.route,
    required this.doseMG,
    required this.times,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'mode': mode, 'ester': ester, 'route': route,
        'doseMG': doseMG, 'times': times,
      };

  factory MedPlan.fromJson(Map<String, dynamic> j) => MedPlan(
        id: (j['id'] ?? newId()).toString(),
        mode: (j['mode'] ?? 'transfem').toString(),
        ester: (j['ester'] ?? 'EV').toString(),
        route: (j['route'] ?? 'oral').toString(),
        doseMG: (j['doseMG'] as num?)?.toDouble() ?? 1,
        times: (j['times'] as List? ?? const ['08:00'])
            .map((e) => e.toString())
            .toList(),
      );
}
