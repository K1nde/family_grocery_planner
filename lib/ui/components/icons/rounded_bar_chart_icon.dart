import 'package:flutter/material.dart';

/// A custom bar chart icon matching Material Design `bar_chart` proportions:
/// - Inactive state: hollow/outlined bars with smooth rounded corners, uniform stroke thickness,
///   and font-like anti-aliasing with softer/lighter edge transitions.
/// - Active state: filled bars with smooth rounded corners and anti-aliased edges.
class RoundedBarChartIcon extends StatelessWidget {
  const RoundedBarChartIcon({
    super.key,
    required this.color,
    this.size = 24.0,
    this.filled = false,
  });

  final Color color;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        isComplex: false,
        willChange: false,
        painter: _RoundedBarChartPainter(
          color: color,
          filled: filled,
        ),
      ),
    );
  }
}

class _RoundedBarChartPainter extends CustomPainter {
  const _RoundedBarChartPainter({
    required this.color,
    required this.filled,
  });

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 24.0;

    // Exact Material Design bar_chart geometry on a 24x24 grid:
    // 3 bars standing on bottom baseline y = 20.0 with 2.0px gaps:
    // - Bar 1 (left):   x = 4.0,  width = 4.0, top = 9.0,  height = 11.0
    // - Bar 2 (middle): x = 10.0, width = 4.0, top = 4.0,  height = 16.0
    // - Bar 3 (right):  x = 16.0, width = 4.0, top = 14.0, height = 6.0
    final double strokeWidth = 1.35 * scale;
    final double cornerRadius = 1.5 * scale;

    final bars = [
      Rect.fromLTWH(4.0 * scale, 9.0 * scale, 4.0 * scale, 11.0 * scale),
      Rect.fromLTWH(10.0 * scale, 4.0 * scale, 4.0 * scale, 16.0 * scale),
      Rect.fromLTWH(16.0 * scale, 14.0 * scale, 4.0 * scale, 6.0 * scale),
    ];

    if (filled) {
      // Soft subpixel anti-aliasing edge fringe for active state
      final fringePaint = Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      // Solid core fill
      final fillPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      for (final rect in bars) {
        final rrect = RRect.fromRectAndRadius(
          rect,
          Radius.circular(cornerRadius),
        );
        canvas.drawRRect(rrect, fringePaint);
        canvas.drawRRect(rrect, fillPaint);
      }
    } else {
      final halfStroke = strokeWidth / 2;
      final centerRadius = Radius.circular(
        (cornerRadius - halfStroke * 0.5).clamp(0.5, 3.0),
      );

      // Layer 1: Soft subpixel anti-aliasing fringe (produces lighter edges identical to font glyphs)
      final fringePaint = Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 0.65 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      // Layer 2: Core crisp uniform stroke
      final corePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      for (final rect in bars) {
        final deflated = rect.deflate(halfStroke);
        final rrect = RRect.fromRectAndRadius(deflated, centerRadius);

        // Draw soft lighter fringe first, then core stroke
        canvas.drawRRect(rrect, fringePaint);
        canvas.drawRRect(rrect, corePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RoundedBarChartPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.filled != filled;
  }
}
