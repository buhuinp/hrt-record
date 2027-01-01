import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

class GlassParams {
  double blur;
  double haze;
  double hazeBlur;
  double refraction;
  double bevel;
  double saturation;
  double brightness;
  double rim;
  double rimWidth;
  double rimTail;
  double rimFocus;
  double rimAdded;
  double dispersion;
  double endShade;
  double contrast;
  double rimBlur;
  double hairline;
  double tintAlpha;

  GlassParams({
    this.blur = 2.5,
    this.haze = 0,
    this.hazeBlur = 0,
    this.refraction = 60,
    this.bevel = 20,
    this.saturation = 1.5,
    this.brightness = 1,
    this.rim = 0.6,
    this.rimWidth = 1.3,
    this.rimTail = 0,
    this.rimFocus = 0,
    this.rimAdded = 0,
    this.dispersion = 0,
    this.endShade = 0,
    this.contrast = 0,
    this.rimBlur = 0,
    this.hairline = 0,
    this.tintAlpha = 0.55,
  });

  void applyExtreme() {
    blur = 16;
    haze = 1.0;
    hazeBlur = 36;
    refraction = 140;
    bevel = 48;
    saturation = 3.5;
    brightness = 1.25;
    rim = 1.2;
    rimWidth = 2.8;
    rimTail = 0.8;
    rimFocus = 1.6;
    rimAdded = 1.0;
    dispersion = 32;
    endShade = 0.3;
    contrast = 1.0;
    rimBlur = 5;
    hairline = 1.0;
    tintAlpha = 0.3;
  }

  LiquidGlassStyle toStyle(ColorScheme cs) {
    final base = LiquidGlassStyle.regular(cs);
    return base.copyWith(
      tint: base.tint.withValues(alpha: tintAlpha.clamp(0.0, 1.0)),
      blur: blur,
      haze: haze,
      hazeBlur: hazeBlur,
      refraction: refraction,
      bevel: bevel,
      saturation: saturation,
      brightness: brightness,
      rim: rim,
      rimWidth: rimWidth,
      rimTail: rimTail,
      rimFocus: rimFocus,
      rimAdded: rimAdded,
      dispersion: dispersion,
      endShade: endShade,
      contrast: contrast,
      rimBlur: rimBlur,
      hairline: hairline,
    );
  }

  Map<String, dynamic> toJson() => {
        'blur': blur, 'haze': haze, 'hazeBlur': hazeBlur, 'refraction': refraction,
        'bevel': bevel, 'saturation': saturation, 'brightness': brightness,
        'rim': rim, 'rimWidth': rimWidth, 'rimTail': rimTail, 'rimFocus': rimFocus,
        'rimAdded': rimAdded, 'dispersion': dispersion, 'endShade': endShade,
        'contrast': contrast, 'rimBlur': rimBlur, 'hairline': hairline,
        'tintAlpha': tintAlpha,
      };

  factory GlassParams.fromJson(Map<String, dynamic>? j) {
    double d(String k, double def) => (j?[k] as num?)?.toDouble() ?? def;
    return GlassParams(
      blur: d('blur', 2.5), haze: d('haze', 0), hazeBlur: d('hazeBlur', 0),
      refraction: d('refraction', 60), bevel: d('bevel', 20),
      saturation: d('saturation', 1.5), brightness: d('brightness', 1),
      rim: d('rim', 0.6), rimWidth: d('rimWidth', 1.3), rimTail: d('rimTail', 0),
      rimFocus: d('rimFocus', 0), rimAdded: d('rimAdded', 0),
      dispersion: d('dispersion', 0), endShade: d('endShade', 0),
      contrast: d('contrast', 0), rimBlur: d('rimBlur', 0),
      hairline: d('hairline', 0), tintAlpha: d('tintAlpha', 0.55),
    );
  }
}

class AppThemeSettings {
  int seedColor;
  String colorStyle;
  String themeMode;
  bool pureBlack;
  String navStyle;
  String tabAnimation;
  String glassMode;
  String fontFamily;
  String textScaleMode;
  double textScale;
  GlassParams glass;

  bool get glassEnabled => glassMode != 'none';
  String get glassQuality => glassMode == 'ultra' ? 'ultra' : 'standard';

  AppThemeSettings({
    this.seedColor = 0xFF007AFF,
    this.colorStyle = 'vivid',
    this.themeMode = 'system',
    this.pureBlack = true,
    this.navStyle = 'floating',
    this.tabAnimation = 'slide',
    this.glassMode = 'ultra',
    this.fontFamily = '',
    this.textScaleMode = 'system',
    this.textScale = 1.0,
    GlassParams? glass,
  }) : glass = glass ?? GlassParams();

  ColorStyle get style => switch (colorStyle) {
        'vivid' => ColorStyle.vivid,
        'tinted' => ColorStyle.tinted,
        'monochrome' => ColorStyle.monochrome,
        _ => ColorStyle.soft,
      };

  Map<String, dynamic> toJson() => {
        'seedColor': seedColor,
        'colorStyle': colorStyle,
        'themeMode': themeMode,
        'pureBlack': pureBlack,
        'navStyle': navStyle,
        'tabAnimation': tabAnimation,
        'glassMode': glassMode,
        'glassEnabled': glassEnabled,
        'glassQuality': glassQuality,
        'fontFamily': fontFamily,
        'textScaleMode': textScaleMode,
        'textScale': textScale,
        'glass': glass.toJson(),
      };

  factory AppThemeSettings.fromJson(Map<String, dynamic>? j) {
    final enabled = (j?['glassEnabled'] as bool?) ?? true;
    final quality = (j?['glassQuality'] ?? 'ultra').toString();
    final mode = (j?['glassMode'] ?? (enabled ? quality : 'none')).toString();
    return AppThemeSettings(
      seedColor: (j?['seedColor'] as num?)?.toInt() ?? 0xFF007AFF,
      colorStyle: (j?['colorStyle'] ?? 'vivid').toString(),
      themeMode: (j?['themeMode'] ?? 'system').toString(),
      pureBlack: (j?['pureBlack'] as bool?) ?? true,
      navStyle: (j?['navStyle'] ?? 'floating').toString(),
      tabAnimation: (j?['tabAnimation'] ?? 'slide').toString(),
      glassMode: mode,
      fontFamily: (j?['fontFamily'] ?? '').toString(),
      textScaleMode: (j?['textScaleMode'] ?? 'system').toString(),
      textScale: (j?['textScale'] as num?)?.toDouble() ?? 1.0,
      glass: GlassParams.fromJson(
        j?['glass'] is Map ? (j!['glass'] as Map).cast<String, dynamic>() : null,
      ),
    );
  }
}
