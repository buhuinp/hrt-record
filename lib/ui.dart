import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import 'pk.dart';

class HrtPage extends StatefulWidget {
  final String title;
  final Widget? leading;
  final List<Widget> actions;
  final Widget body;
  final Widget? foot;
  final double? footInset;

  const HrtPage({
    super.key,
    required this.title,
    this.leading,
    this.actions = const [],
    required this.body,
    this.foot,
    this.footInset,
  });

  @override
  State<HrtPage> createState() => _HrtPageState();
}

class _HrtPageState extends State<HrtPage> {
  final ValueNotifier<bool> _loading = ValueNotifier(false);

  @override
  void dispose() {
    _loading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final foot = keyboardOpen ? null : widget.foot;
    return PrismScaffold(
      bar: ScaffoldBar(
        isCompact: false,
        listenable: _loading,
        loading: _loading,
        builder: (_) => AppBar(
          leading: widget.leading,
          title: Text(widget.title),
          actions: widget.actions,
        ),
      ),
      foot: foot,
      footInset: foot != null ? (widget.footInset ?? NavigationDock.insetOf(context)) : 0.0,
      body: widget.body,
    );
  }
}

/// Visible press feedback for every tappable control.
class TapFeedback extends StatefulWidget {
  final Widget child;
  const TapFeedback({super.key, required this.child});

  @override
  State<TapFeedback> createState() => _TapFeedbackState();
}

class _TapFeedbackState extends State<TapFeedback> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: _down ? 0.82 : 1.0,
          duration: const Duration(milliseconds: 90),
          child: widget.child,
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const PrimaryButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(onPressed: onPressed, child: Text(label)),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const SecondaryButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(onPressed: onPressed, child: Text(label)),
    );
  }
}

class RoundActionButton extends StatelessWidget {
  final Glyph glyph;
  final VoidCallback? onPressed;
  final String? tooltip;
  const RoundActionButton({
    super.key,
    required this.glyph,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final bg = cs.brightness == Brightness.light
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF141414);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0x18000000),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: GlyphIcon(glyph, size: 22, color: cs.onSurface),
        style: ButtonStyle.from(
          foregroundColor: cs.onSurface,
          backgroundColor: bg,
          shape: CircleBorder(
            side: BorderSide(color: cs.outlineVariant, width: 1.2),
          ),
          fixedSize: const Size(44, 44),
          minimumSize: const Size(44, 44),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  const CardBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        onPressed: onTap,
        padding: padding,
        child: child,
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: AppTextStyle.headline
                  .of(context, emphasized: true)
                  .copyWith(color: cs.onSurface),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Ported from Kira's CopyRow: tap to copy, with a small confirmation dialog.
class CopyRow extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;

  const CopyRow({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: value));
        if (!context.mounted) return;
        await showFloatingDialog<void>(
          context: context,
          child: AlertDialog(
            title: '已复制',
            child: Text(value),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('好'),
              ),
            ],
          ),
        );
      },
      child: ListRow(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: const GlyphIcon(Glyphs.copy),
      ),
    );
  }
}

/// Ported from Kira's Collapsible: tap the header to unfold the content.
class AppCollapsible extends StatefulWidget {
  final String title;
  final String? value;
  final Widget child;
  final bool initiallyOpen;

  const AppCollapsible({
    super.key,
    required this.title,
    this.value,
    required this.child,
    this.initiallyOpen = false,
  });

  @override
  State<AppCollapsible> createState() => _AppCollapsibleState();
}

class _AppCollapsibleState extends State<AppCollapsible> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return CardBox(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: ListRow(
              title: Text(widget.title),
              subtitle: widget.value == null ? null : Text(widget.value!),
              trailing: GlyphIcon(_open ? Glyphs.chevronDown : Glyphs.chevronForward),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: DefaultTextStyle(
                style: AppTextStyle.body
                    .of(context)
                    .copyWith(color: cs.onSurfaceVariant),
                child: widget.child,
              ),
            ),
            crossFadeState: _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 180),
          ),
        ],
      ),
    );
  }
}

Future<void> showAppAlert(
  BuildContext context, {
  required String title,
  required String body,
}) {
  return showFloatingDialog<void>(
    context: context,
    child: AlertDialog(
      title: title,
      child: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('好'),
        ),
      ],
    ),
  );
}

class LevelChart extends StatelessWidget {
  final List<PkPoint> points;
  final double nowH;
  final String unit;
  final Color color;

  const LevelChart({
    super.key,
    required this.points,
    required this.nowH,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      width: double.infinity,
      child: CustomPaint(
        painter: _ChartPainter(
          points: points,
          nowH: nowH,
          color: color,
          gridColor: context.colorScheme.outlineVariant,
          textColor: context.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<PkPoint> points;
  final double nowH;
  final Color color;
  final Color gridColor;
  final Color textColor;

  _ChartPainter({
    required this.points,
    required this.nowH,
    required this.color,
    required this.gridColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const left = 48.0;
    const right = 10.0;
    const top = 12.0;
    const bottom = 24.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    if (w <= 0 || h <= 0) return;

    final t0 = points.first.tH;
    final t1 = points.last.tH;
    var maxV = 1.0;
    for (final p in points) {
      if (p.value > maxV) maxV = p.value;
    }
    maxV = maxV * 1.15;

    double xOf(double t) => left + (t - t0) / (t1 - t0) * w;
    double yOf(double v) => top + h - (v / maxV) * h;

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final labelStyle = TextStyle(fontSize: 10, color: textColor);
    for (var i = 0; i <= 3; i++) {
      final y = top + h * i / 3;
      canvas.drawLine(Offset(left, y), Offset(left + w, y), grid);
      final value = maxV * (1 - i / 3);
      final tp = TextPainter(
        text: TextSpan(text: value.toStringAsFixed(value >= 100 ? 0 : 1), style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    final xs = <double>[];
    final ys = <double>[];
    for (final p in points) {
      xs.add(xOf(p.tH));
      ys.add(yOf(p.value));
    }
    final path = Path()..moveTo(xs.first, ys.first);
    if (xs.length >= 2) {
      final n = xs.length;
      final dx = List<double>.filled(n - 1, 0);
      final delta = List<double>.filled(n - 1, 0);
      for (var i = 0; i < n - 1; i++) {
        dx[i] = math.max(1e-9, xs[i + 1] - xs[i]);
        delta[i] = (ys[i + 1] - ys[i]) / dx[i];
      }
      final m = List<double>.filled(n, 0);
      m[0] = delta[0];
      m[n - 1] = delta[n - 2];
      for (var i = 1; i < n - 1; i++) {
        m[i] = delta[i - 1] * delta[i] <= 0
            ? 0
            : (delta[i - 1] + delta[i]) / 2;
      }
      for (var i = 0; i < n - 1; i++) {
        if (delta[i] == 0) {
          m[i] = 0;
          m[i + 1] = 0;
        } else {
          final a = m[i] / delta[i];
          final b = m[i + 1] / delta[i];
          final s2 = a * a + b * b;
          if (s2 > 9) {
            final t = 3 / math.sqrt(s2);
            m[i] = t * a * delta[i];
            m[i + 1] = t * b * delta[i];
          }
        }
      }
      for (var i = 0; i < n - 1; i++) {
        final h = dx[i];
        path.cubicTo(
          xs[i] + h / 3,
          ys[i] + m[i] * h / 3,
          xs[i + 1] - h / 3,
          ys[i + 1] - m[i + 1] * h / 3,
          xs[i + 1],
          ys[i + 1],
        );
      }
    }
    final fill = Path.from(path)
      ..lineTo(xOf(t1), top + h)
      ..lineTo(xOf(t0), top + h)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.02)],
      ).createShader(Rect.fromLTWH(left, top, w, h));
    canvas.drawPath(fill, fillPaint);

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, line);

    if (nowH >= t0 && nowH <= t1) {
      final nx = xOf(nowH);
      final nowPaint = Paint()
        ..color = textColor.withValues(alpha: 0.45)
        ..strokeWidth = 1;
      canvas.drawLine(Offset(nx, top), Offset(nx, top + h), nowPaint);
    }

    final labels = ['-7d', '-5d', '-3d', '-1d', '现在'];
    for (var i = 0; i < labels.length; i++) {
      final t = t0 + (t1 - t0) * i / (labels.length - 1);
      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final rawX = xOf(t) - tp.width / 2;
      final x = rawX.clamp(left, left + w - tp.width).toDouble();
      tp.paint(canvas, Offset(x, size.height - tp.height - 2));
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.points != points || old.nowH != nowH || old.color != color;
}
