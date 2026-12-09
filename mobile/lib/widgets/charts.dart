import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../config/theme.dart';

/// Tiny area sparkline for stat cards.
class Sparkline extends StatelessWidget {
  final List<int> values;
  final Color color;
  final double width;
  final double height;
  const Sparkline({super.key, required this.values, required this.color, this.width = 72, this.height = 30});

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return SizedBox(width: width, height: height);
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _LinePainter([_Series('s', color, values)], fill: true, stroke: 2)),
    );
  }
}

class ChartSeries {
  final String label;
  final Color color;
  final List<int> values;
  const ChartSeries(this.label, this.color, this.values);
}

/// Multi-series line chart with tap/drag tooltip and toggleable legend.
class LineChart extends StatefulWidget {
  final List<DateTime> days;
  final List<ChartSeries> series;
  final double height;
  const LineChart({super.key, required this.days, required this.series, this.height = 200});

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart> {
  final Set<String> _hidden = {};
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final visible = widget.series.where((s) => !_hidden.contains(s.label)).toList();
    final n = widget.days.length;
    final maxV = math.max(1, visible.expand((s) => s.values).fold<int>(0, math.max));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.series.map((s) {
            final off = _hidden.contains(s.label);
            return GestureDetector(
              onTap: () => setState(() => off ? _hidden.remove(s.label) : _hidden.add(s.label)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: off ? Colors.transparent : AppTheme.backgroundColor,
                  border: Border.all(color: off ? AppTheme.dividerColor : Colors.transparent),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: off ? AppTheme.dividerColor : s.color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(s.label,
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: off ? AppTheme.textLight : AppTheme.textPrimary)),
                ]),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, c) {
          const leftPad = 28.0;
          final w = c.maxWidth - leftPad;
          int idxAt(double dx) => n <= 1 ? 0 : (((dx - leftPad) / w) * (n - 1)).round().clamp(0, n - 1);
          return GestureDetector(
            onTapDown: (d) => setState(() => _hover = idxAt(d.localPosition.dx)),
            onHorizontalDragUpdate: (d) => setState(() => _hover = idxAt(d.localPosition.dx)),
            onHorizontalDragEnd: (_) => setState(() => _hover = null),
            child: SizedBox(
              height: widget.height,
              child: Stack(children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GridPainter(maxV, leftPad),
                    foregroundPainter: _LinePainter(
                      visible.map((s) => _Series(s.label, s.color, s.values)).toList(),
                      fill: true,
                      stroke: 2.5,
                      maxOverride: maxV,
                      leftPad: leftPad,
                      bottomPad: 18,
                      hover: _hover,
                    ),
                  ),
                ),
                // x labels
                Positioned(
                  left: leftPad,
                  right: 0,
                  bottom: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [0, n ~/ 2, n - 1]
                        .where((i) => i >= 0 && i < n)
                        .map((i) => Text(DateFormat('MMM d').format(widget.days[i]),
                            style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppTheme.textLight)))
                        .toList(),
                  ),
                ),
                if (_hover != null && visible.isNotEmpty)
                  Positioned(
                    top: 0,
                    left: (_hover! / math.max(1, n - 1)) > 0.5 ? null : leftPad + 8,
                    right: (_hover! / math.max(1, n - 1)) > 0.5 ? 8 : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: AppTheme.darkBackground, borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(DateFormat('EEE, MMM d').format(widget.days[_hover!]),
                              style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                          const SizedBox(height: 4),
                          ...visible.map((s) => Row(mainAxisSize: MainAxisSize.min, children: [
                                Container(width: 6, height: 6, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
                                const SizedBox(width: 6),
                                Text('${s.label}: ${s.values[_hover!]}',
                                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: Colors.white70)),
                              ])),
                        ],
                      ),
                    ),
                  ),
              ]),
            ),
          );
        }),
      ],
    );
  }
}

class _Series {
  final String key;
  final Color color;
  final List<int> values;
  _Series(this.key, this.color, this.values);
}

class _GridPainter extends CustomPainter {
  final int maxV;
  final double leftPad;
  _GridPainter(this.maxV, this.leftPad);

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height - 18;
    final p = Paint()
      ..color = AppTheme.dividerColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = h - (h * i / 3);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), p);
      final tp = TextPainter(
        text: TextSpan(
            text: '${(maxV * i / 3).round()}',
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppTheme.textLight)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) => old.maxV != maxV;
}

class _LinePainter extends CustomPainter {
  final List<_Series> series;
  final bool fill;
  final double stroke;
  final int? maxOverride;
  final double leftPad;
  final double bottomPad;
  final int? hover;

  _LinePainter(this.series,
      {this.fill = false, this.stroke = 2, this.maxOverride, this.leftPad = 0, this.bottomPad = 0, this.hover});

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;
    final w = size.width - leftPad;
    final h = size.height - bottomPad - 2;
    final maxV = maxOverride ?? math.max(1, series.expand((s) => s.values).fold<int>(0, math.max));

    for (final s in series) {
      final n = s.values.length;
      if (n < 2) continue;
      Offset pt(int i) => Offset(leftPad + w * i / (n - 1), 2 + h - (s.values[i] / maxV) * h);
      final path = Path()..moveTo(pt(0).dx, pt(0).dy);
      for (var i = 1; i < n; i++) {
        final a = pt(i - 1), b = pt(i);
        final mx = (a.dx + b.dx) / 2;
        path.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
      }
      if (fill) {
        final area = Path.from(path)
          ..lineTo(pt(n - 1).dx, 2 + h)
          ..lineTo(pt(0).dx, 2 + h)
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [s.color.withOpacity(0.22), s.color.withOpacity(0)],
            ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
      if (hover != null && hover! < n) {
        final p = pt(hover!);
        canvas.drawCircle(p, 5, Paint()..color = Colors.white);
        canvas.drawCircle(
            p,
            5,
            Paint()
              ..color = s.color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5);
      }
    }
    if (hover != null) {
      final n = series.first.values.length;
      final x = leftPad + w * hover! / math.max(1, n - 1);
      canvas.drawLine(Offset(x, 2), Offset(x, 2 + h), Paint()..color = AppTheme.textLight.withOpacity(0.6));
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => true;
}

/// 24-bar chart of activity by hour of day.
class HourBars extends StatelessWidget {
  final List<int> hours; // length 24
  const HourBars({super.key, required this.hours});

  @override
  Widget build(BuildContext context) {
    final maxV = math.max(1, hours.fold<int>(0, math.max));
    final peak = hours.indexOf(hours.fold<int>(0, math.max));
    return Column(children: [
      SizedBox(
        height: 110,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(24, (h) {
            final v = hours[h];
            final isPeak = h == peak && v > 0;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: math.max(0.04, v / maxV)),
                  duration: Duration(milliseconds: 500 + h * 15),
                  curve: Curves.easeOutCubic,
                  builder: (_, f, __) => FractionallySizedBox(
                    heightFactor: f,
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isPeak ? AppTheme.primaryColor : AppTheme.primaryColor.withOpacity(0.25),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
      const SizedBox(height: 6),
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('00', style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppTheme.textLight)),
          Text('06', style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppTheme.textLight)),
          Text('12', style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppTheme.textLight)),
          Text('18', style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppTheme.textLight)),
          Text('23', style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppTheme.textLight)),
        ],
      ),
    ]);
  }
}
