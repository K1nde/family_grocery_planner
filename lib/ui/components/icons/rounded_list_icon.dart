import 'package:flutter/material.dart';

/// Кастомная иконка списка для нижней панели навигации в едином стиле
/// с [RoundedBarChartIcon]:
/// - Неактивное состояние: контур документа со скруглёнными углами и 3 строками чек-листа.
/// - Активное состояние: сплошная заливка с вырезанными (knockout) строками и чекбоксами внутри.
class RoundedListIcon extends StatelessWidget {
  const RoundedListIcon({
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
        painter: _RoundedListPainter(
          color: color,
          filled: filled,
        ),
      ),
    );
  }
}

class _RoundedListPainter extends CustomPainter {
  const _RoundedListPainter({
    required this.color,
    required this.filled,
  });

  final Color color;
  final bool filled;

  static const _rowYs = [8.2, 12.0, 15.8];

  List<RRect> _buildInnerShapes(double scale) {
    final bulletRadius = Radius.circular(0.55 * scale);
    final lineHeight = 1.45 * scale;
    final lineRadius = Radius.circular(lineHeight / 2);

    return [
      for (var i = 0; i < _rowYs.length; i++) ...[
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(8.3 * scale, _rowYs[i] * scale),
            width: 1.75 * scale,
            height: 1.75 * scale,
          ),
          bulletRadius,
        ),
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            10.9 * scale,
            _rowYs[i] * scale - lineHeight / 2,
            (i == 2 ? 14.8 : 16.5) * scale,
            _rowYs[i] * scale + lineHeight / 2,
          ),
          lineRadius,
        ),
      ],
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 24.0;
    final double strokeWidth = 1.4 * scale;
    final double cornerRadius = 3.2 * scale;

    final outerRect = Rect.fromLTRB(
      4.5 * scale,
      3.2 * scale,
      19.5 * scale,
      20.8 * scale,
    );
    final innerShapes = _buildInnerShapes(scale);

    if (filled) {
      final outerRRect = RRect.fromRectAndRadius(
        outerRect,
        Radius.circular(cornerRadius),
      );

      // Мягкое субпиксельное сглаживание контура, аналогичное RoundedBarChartIcon
      final fringePaint = Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      final fillPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRRect(outerRRect);
      for (final shape in innerShapes) {
        path.addRRect(shape);
      }

      canvas.drawRRect(outerRRect, fringePaint);
      canvas.drawPath(path, fillPaint);
    } else {
      final halfStroke = strokeWidth / 2;
      final centerRadius = Radius.circular(
        (cornerRadius - halfStroke * 0.5).clamp(0.5, 4.0),
      );
      final deflatedOuter = RRect.fromRectAndRadius(
        outerRect.deflate(halfStroke),
        centerRadius,
      );

      final fringePaint = Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 0.65 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      final corePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      final innerPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      canvas.drawRRect(deflatedOuter, fringePaint);
      canvas.drawRRect(deflatedOuter, corePaint);

      for (final shape in innerShapes) {
        canvas.drawRRect(shape, innerPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RoundedListPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.filled != filled;
  }
}
