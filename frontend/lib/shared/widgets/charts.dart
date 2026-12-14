import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

class Seg {
  final String label;
  final double value;
  final Color color;
  const Seg(this.label, this.value, this.color);
}

class DonutChart extends StatelessWidget {
  final List<Seg> segments;
  final double size;
  final String centerValue, centerLabel;
  const DonutChart({super.key, required this.segments, this.size = 130, required this.centerValue, required this.centerLabel});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(size: Size(size, size), painter: _DonutPainter(segments)),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text(centerValue, style: AppText.h2),
            Text(centerLabel, style: AppText.caption),
          ]),
        ]),
      );
}

class _DonutPainter extends CustomPainter {
  final List<Seg> segs;
  _DonutPainter(this.segs);
  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.neutralLight;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final total = segs.fold<double>(0, (a, b) => a + b.value);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (final s in segs) {
      if (s.value <= 0) continue;
      final sweep = s.value / total * math.pi * 2;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = s.color;
      canvas.drawArc(rect, start, math.max(0.001, sweep - 0.04), false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.segs != segs;
}

class Legend extends StatelessWidget {
  final List<Seg> segments;
  const Legend(this.segments, {super.key});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: segments
            .map((s) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text('${s.label}  ', style: AppText.body),
                    Text(s.value.round().toString(), style: AppText.bodySemi),
                  ]),
                ))
            .toList(),
      );
}

class BarRow extends StatelessWidget {
  final String label;
  final double value, max;
  final String? trailing;
  final Color color;
  const BarRow({super.key, required this.label, required this.value, required this.max, this.trailing, this.color = AppColors.primary});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          Row(children: [
            Expanded(child: Text(label, style: AppText.body, overflow: TextOverflow.ellipsis)),
            Text(trailing ?? value.round().toString(), style: AppText.bodySemi),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: max <= 0 ? 0 : (value / max).clamp(0, 1).toDouble(),
              minHeight: 8,
              backgroundColor: AppColors.neutralLight,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ]),
      );
}
