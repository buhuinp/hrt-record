import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import 'pk.dart';

class HrtPage extends StatefulWidget {
  final String title;
  final List<Widget> actions;
  final Widget body;
  final Widget? foot;

  const HrtPage({
    super.key,
    required this.title,
    this.actions = const [],
    required this.body,
    this.foot,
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
    final hasFoot = widget.foot != null;
    return PrismScaffold(
      bar: ScaffoldBar(
        isCompact: false,
        listenable: _loading,
        loading: _loading,
        builder: (_) => AppBar(
          title: Text(widget.title),
          actions: widget.actions,
        ),
      ),
      foot: widget.foot,
      footInset: hasFoot ? NavigationDock.insetOf(context) : 0.0,
      body: widget.body,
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
          unit: unit,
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
  final String unit;
  final Color color;
  final Color gridColor;
  final Color textColor;

  _ChartPainter({
    required this.points,
    required this.nowH,
    required this.unit,
    required this.color,
    required this.gridColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const left = 44.0;
    const right = 8.0;
    const top = 10.0;
    const bottom = 22.0;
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

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final x = xOf(p.tH);
      final y = yOf(p.value);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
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

    final unitPainter = TextPainter(
      text: TextSpan(text: unit, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    unitPainter.paint(canvas, Offset(left, size.height - unitPainter.height - 2));

    final days = ['-7d', '-5d', '-3d', '-1d', '现在'];
    for (var i = 0; i < days.length; i++) {
      final t = t0 + (t1 - t0) * i / (days.length - 1);
      final tp = TextPainter(
        text: TextSpan(text: days[i], style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(math.max(left, math.min(xOf(t) - tp.width / 2, left + w - tp.width)), size.height - tp.height - 2));
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.points != points || old.nowH != nowH || old.color != color;
}
