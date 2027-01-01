import 'dart:math' as math;

import 'models.dart';

class PkParams {
  double e2Clear;
  double e2ClearInj;
  double oralBio;
  double gelArm;
  double gelThigh;
  double gelScrotal;

  PkParams({
    this.e2Clear = 0.41,
    this.e2ClearInj = 0.041,
    this.oralBio = 0.03,
    this.gelArm = 0.05,
    this.gelThigh = 0.05,
    this.gelScrotal = 0.25,
  });

  Map<String, dynamic> toJson() => {
        'e2Clear': e2Clear,
        'e2ClearInj': e2ClearInj,
        'oralBio': oralBio,
        'gelArm': gelArm,
        'gelThigh': gelThigh,
        'gelScrotal': gelScrotal,
      };

  factory PkParams.fromJson(Map<String, dynamic>? j) {
    double d(String k, double def) => (j?[k] as num?)?.toDouble() ?? def;
    return PkParams(
      e2Clear: d('e2Clear', 0.41),
      e2ClearInj: d('e2ClearInj', 0.041),
      oralBio: d('oralBio', 0.03),
      gelArm: d('gelArm', 0.05),
      gelThigh: d('gelThigh', 0.05),
      gelScrotal: d('gelScrotal', 0.25),
    );
  }
}

class PkPoint {
  final double tH;
  final double value;
  const PkPoint(this.tH, this.value);
}

double _expDivDiff1(double x, double y, double tau) {
  final z = (y - x).abs() * tau / 2;
  if (z > 1) return (math.exp(-x * tau) - math.exp(-y * tau)) / (x - y);
  final sinhZ = (math.exp(z) - math.exp(-z)) / 2;
  final sinhc = z == 0 ? 1.0 : sinhZ / z;
  return -tau * math.exp(-(x + y) / 2 * tau) * sinhc;
}

double _expDivDiff2(double a, double b, double c, double tau) {
  var x = a, y = b, z = c;
  if (x > y) { final t = x; x = y; y = t; }
  if (y > z) { final t = y; y = z; z = t; }
  if (x > y) { final t = x; x = y; y = t; }
  if ((z - x) * tau >= 0.5) {
    return (_expDivDiff1(y, z, tau) - _expDivDiff1(x, y, tau)) / (z - x);
  }
  final mean = (x + y + z) / 3;
  final ua = (mean - x) * tau;
  final ub = (mean - y) * tau;
  final uc = (mean - z) * tau;
  var h1 = 1.0, h2 = 1.0, h3 = 1.0;
  var fact = 2.0;
  var sum = 0.5;
  for (var j = 1; j < 20; j++) {
    h1 *= ua;
    h2 = h1 + ub * h2;
    h3 = h2 + uc * h3;
    fact *= (j + 2);
    sum += h3 / fact;
  }
  return tau * tau * math.exp(-mean * tau) * sum;
}

double _a2(double tau, double dose, double f, double ka, double ke) {
  if (ka <= 0 || dose <= 0) return 0;
  return -dose * f * ka * _expDivDiff1(ka, ke, tau);
}

double _a3(double tau, double dose, double f, double k1, double k2, double k3) {
  if (k1 <= 0 || dose <= 0) return 0;
  return dose * f * k1 * k2 * _expDivDiff2(k1, k2, k3, tau);
}

double _toE2Factor(String ester) {
  if (ester == 'E2') return 1.0;
  if (kTestosteroneEsters.contains(ester)) return 288.42 / (kEsters[ester]?.mw ?? 1);
  if (kEstrogenEsters.contains(ester)) return 272.38 / (kEsters[ester]?.mw ?? 1);
  return 1.0;
}

const Map<String, double> _fracFast = {
  'EB': 0.9, 'EV': 0.4, 'EC': 0.229164549, 'EN': 0.05, 'EU': 0.08, 'E2': 1.0,
};
const Map<String, double> _k1Fast = {
  'EB': 0.144, 'EV': 0.0216, 'EC': 0.005035046, 'EN': 0.001, 'EU': 0.006, 'E2': 0.5,
};
const Map<String, double> _k1Slow = {
  'EB': 0.114, 'EV': 0.0138, 'EC': 0.004510574, 'EN': 0.005, 'EU': 0.0022, 'E2': 0.0,
};
const Map<String, double> _esterK2 = {
  'EB': 0.09, 'EV': 0.07, 'EC': 0.045, 'EN': 0.015, 'EU': 0.012, 'E2': 0.0,
};
const Map<String, double> _e2Formation = {
  'EB': 0.1092, 'EV': 0.0623, 'EC': 0.1173, 'EN': 0.12, 'EU': 0.04, 'E2': 1.0,
};

const Map<String, double> _tFracFast = {'TC': 0.35, 'TE': 0.4, 'TU': 0.0, 'T': 1.0};
final Map<String, double> _tK1Fast = {
  'TC': 0.025, 'TE': 0.035, 'TU': math.ln2 / (50 * 24), 'T': 0.5,
};
final Map<String, double> _tK1Slow = {
  'TC': 0.005, 'TE': 0.008, 'TU': math.ln2 / (50 * 24), 'T': 0.0,
};
const Map<String, double> _tK2 = {'TC': 0.2, 'TE': 0.2, 'TU': 0.036, 'T': 0.0};

double _gelBio(String ester, Map<String, dynamic> extras, PkParams p) {
  final site = (extras['gelSite'] ?? 'arm').toString();
  if (kTestosteroneEsters.contains(ester)) {
    return site == 'scrotal' ? 0.50 : 0.10;
  }
  if (site == 'scrotal') return p.gelScrotal;
  if (site == 'thigh') return p.gelThigh;
  return p.gelArm;
}

double _thetaOf(Map<String, dynamic> extras) {
  final direct = extras['sublingualTheta'];
  if (direct is num) return direct.toDouble().clamp(0.0, 1.0).toDouble();
  final tier = extras['sublingualTier'];
  final idx = tier is num ? tier.round().clamp(0, 3).toInt() : 2;
  return const [0.01, 0.04, 0.11, 0.18][idx];
}

class _Kernel {
  final String kind;
  final double startH;
  final double dose;
  final double k3;
  final double f;
  final double fracFast;
  final double k1Fast;
  final double k1Slow;
  final double k2;
  final double k2Slow;
  final double k3Fast;
  final double fFast;
  final double fSlow;
  final double rateMGh;
  final double wearH;

  _Kernel({
    required this.kind,
    required this.startH,
    required this.dose,
    required this.k3,
    required this.f,
    this.fracFast = 1,
    this.k1Fast = 0,
    this.k1Slow = 0,
    this.k2 = 0,
    this.k2Slow = 0,
    this.k3Fast = 0,
    this.fFast = 0,
    this.fSlow = 0,
    this.rateMGh = 0,
    this.wearH = double.infinity,
  });

  double amountAt(double tH) {
    final tau = tH - startH;
    if (tau < 0) return 0;
    switch (kind) {
      case 'injection':
        final df = dose * fracFast;
        final ds = dose * (1 - fracFast);
        if (k2 > 0) {
          return _a3(tau, df, f, k1Fast, k2, k3) + _a3(tau, ds, f, k1Slow, k2, k3);
        }
        return _a2(tau, df, f, k1Fast, k3) + _a2(tau, ds, f, k1Slow, k3);
      case 'oral':
        if (k2 > 0) return _a3(tau, dose, f, k1Fast, k2, k3);
        return _a2(tau, dose, f, k1Fast, k3);
      case 'sublingual':
        final df = dose * fracFast;
        final ds = dose * (1 - fracFast);
        final fast = k2 > 0
            ? _a3(tau, df, fFast, k1Fast, k2, k3Fast)
            : _a2(tau, df, fFast, k1Fast, k3Fast);
        final slow = k2Slow > 0
            ? _a3(tau, ds, fSlow, k1Slow, k2Slow, k3)
            : _a2(tau, ds, fSlow, k1Slow, k3);
        return fast + slow;
      case 'gel':
        return _a2(tau, dose, f, k1Fast, k3);
      case 'patch':
        if (rateMGh > 0) {
          if (tau <= wearH) {
            return (rateMGh / k3) * (1 - math.exp(-k3 * tau));
          }
          final atRemoval = (rateMGh / k3) * (1 - math.exp(-k3 * wearH));
          return atRemoval * math.exp(-k3 * (tau - wearH));
        }
        final under = _a2(tau, dose, f, k1Fast, k3);
        if (tau > wearH) {
          final atRemoval = _a2(wearH, dose, f, k1Fast, k3);
          return atRemoval * math.exp(-k3 * (tau - wearH));
        }
        return under;
    }
    return 0;
  }
}

_Kernel? _kernelFor(DoseEvent e, double weightKg, List<DoseEvent> all, PkParams p) {
  final isE2 = kEstrogenEsters.contains(e.ester);
  final isT = kTestosteroneEsters.contains(e.ester);
  if (!isE2 && !isT) return null;
  if (e.route == 'patchRemove') return null;
  final wf = math.pow(weightKg / 70.0, -0.25).toDouble();
  final startH = e.timeH;
  final dose = e.doseMG;
  final extras = e.extras;

  if (isE2) {
    final toE2 = _toE2Factor(e.ester);
    final k3 = (e.route == 'injection' ? p.e2ClearInj : p.e2Clear) * wf;
    switch (e.route) {
      case 'injection':
        final ff = _e2Formation[e.ester] ?? 0.08;
        return _Kernel(
          kind: 'injection', startH: startH, dose: dose, k3: k3,
          f: ff * toE2, fracFast: _fracFast[e.ester] ?? 0.5,
          k1Fast: _k1Fast[e.ester] ?? 0.1, k1Slow: _k1Slow[e.ester] ?? 0.01,
          k2: _esterK2[e.ester] ?? 0,
        );
      case 'oral':
        final k1 = e.ester == 'EV' ? 0.05 : 0.32;
        final k2 = e.ester == 'EV' ? 0.0 : math.ln2 / 14.36;
        return _Kernel(
          kind: 'oral', startH: startH, dose: dose, k3: k3,
          f: p.oralBio * toE2, k1Fast: k1, k2: k2,
        );
      case 'sublingual':
        final theta = _thetaOf(extras);
        final k2 = _esterK2[e.ester] ?? 0;
        return _Kernel(
          kind: 'sublingual', startH: startH, dose: dose, k3: k3,
          f: theta * toE2 + (1 - theta) * p.oralBio * toE2,
          fracFast: theta, k1Fast: 1.8,
          k1Slow: e.ester == 'EV' ? 0.05 : 0.32, k2: k2,
          k2Slow: e.ester == 'EV' ? 0.0 : math.ln2 / 14.36,
          k3Fast: k2 == 0 ? k3 * (1.2 / 0.41) : k3,
          fFast: toE2, fSlow: p.oralBio * toE2,
        );
      case 'gel':
        return _Kernel(
          kind: 'gel', startH: startH, dose: dose, k3: k3,
          f: _gelBio(e.ester, extras, p) * toE2, k1Fast: 0.0193,
        );
      case 'patchApply':
        final rate = (extras['releaseRateUGPerDay'] as num?)?.toDouble() ?? 0;
        final wear = (extras['patchWearH'] as num?)?.toDouble() ?? 84.0;
        return _Kernel(
          kind: 'patch', startH: startH, dose: dose, k3: k3,
          f: toE2, k1Fast: 0.0075,
          rateMGh: rate > 0 ? rate / 24 / 1000 * toE2 : 0,
          wearH: wear > 0 ? wear : 84.0,
        );
    }
  } else {
    final k3 = ((e.route == 'injection' || e.route == 'sc') ? 0.035 : 0.5) * wf;
    switch (e.route) {
      case 'injection':
      case 'sc':
        return _Kernel(
          kind: 'injection', startH: startH, dose: dose, k3: k3,
          f: e.ester == 'T' ? 1.0 : 0.043,
          fracFast: _tFracFast[e.ester] ?? 0.4,
          k1Fast: _tK1Fast[e.ester] ?? 0.035,
          k1Slow: _tK1Slow[e.ester] ?? 0.008,
          k2: _tK2[e.ester] ?? 0.2,
        );
      case 'gel':
        return _Kernel(
          kind: 'gel', startH: startH, dose: dose, k3: k3,
          f: _gelBio(e.ester, extras, p), k1Fast: 0.05,
        );
      case 'patchApply':
        final rate = (extras['releaseRateUGPerDay'] as num?)?.toDouble() ?? 0;
        final wear = (extras['patchWearH'] as num?)?.toDouble() ?? 84.0;
        return _Kernel(
          kind: 'patch', startH: startH, dose: dose, k3: k3, f: 1.0,
          k1Fast: 0.03,
          rateMGh: rate > 0 ? rate / 24 / 1000 : 0,
          wearH: wear > 0 ? wear : 84.0,
        );
      case 'oral':
        return _Kernel(
          kind: 'oral', startH: startH, dose: dose, k3: k3,
          f: 0.043, k1Fast: 0.32,
        );
      default:
        return _Kernel(
          kind: 'gel', startH: startH, dose: dose, k3: k3,
          f: 0.1, k1Fast: 0.05,
        );
    }
  }
  return null;
}

double levelAt(List<DoseEvent> doses, String mode, double weightKg, double tH, {PkParams? params}) {
  final p = params ?? PkParams();
  var total = 0.0;
  for (final d in doses) {
    if (d.mode != mode) continue;
    final k = _kernelFor(d, weightKg, doses, p);
    if (k != null) total += k.amountAt(tH);
  }
  return mode == 'transfem'
      ? total * 1e6 / (2.0 * weightKg)
      : total * 1e5 / (1.0 * weightKg);
}

List<PkPoint> simulatePk({
  required List<DoseEvent> doses,
  required String mode,
  required double weightKg,
  int? nowMs,
  int daysBack = 7,
  int hoursAhead = 12,
  PkParams? params,
}) {
  final p = params ?? PkParams();
  final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
  final endH = (now + hoursAhead * 3600000) / 3600000.0;
  final startH = (now - daysBack * 86400000) / 3600000.0;
  final kernels = <_Kernel>[];
  for (final d in doses) {
    if (d.mode != mode) continue;
    final k = _kernelFor(d, weightKg, doses, p);
    if (k != null) kernels.add(k);
  }
  const step = 0.25;
  final n = ((endH - startH) / step).ceil();
  final pts = <PkPoint>[];
  for (var i = 0; i <= n; i++) {
    final t = startH + i * step;
    var total = 0.0;
    for (final k in kernels) {
      total += k.amountAt(t);
    }
    final v = mode == 'transfem'
        ? total * 1e6 / (2.0 * weightKg)
        : total * 1e5 / (1.0 * weightKg);
    pts.add(PkPoint(t, v));
  }
  return pts;
}
