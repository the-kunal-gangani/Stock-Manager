import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class WelcomeMarketArt extends StatelessWidget {
  const WelcomeMarketArt({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MarketHeroPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class Sparkline extends StatelessWidget {
  const Sparkline({required this.values, required this.color, super.key});

  final List<double> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SparklinePainter(values: values, color: color),
      child: const SizedBox(width: 76, height: 36),
    );
  }
}

class _MarketHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.border.withValues(alpha: 0.42)
      ..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += 38) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y <= size.height; y += 38) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final candleData = <(double, double, double, bool)>[
      (0.12, 0.65, 0.33, true),
      (0.23, 0.56, 0.44, false),
      (0.34, 0.60, 0.31, true),
      (0.45, 0.45, 0.25, true),
      (0.56, 0.48, 0.30, false),
      (0.67, 0.36, 0.20, true),
      (0.78, 0.30, 0.16, true),
      (0.89, 0.22, 0.12, true),
    ];
    for (final (xRatio, topRatio, bottomRatio, rising) in candleData) {
      final color = rising ? AppColors.accent : AppColors.error;
      final paint = Paint()..color = color.withValues(alpha: 0.75);
      final x = size.width * xRatio;
      final top = size.height * topRatio;
      final bottom = size.height * bottomRatio;
      canvas.drawLine(
        Offset(x, top - size.height * 0.1),
        Offset(x, bottom + size.height * 0.1),
        paint..strokeWidth = 2,
      );
      final bodyTop = top < bottom ? top : bottom;
      final bodyBottom = top < bottom ? bottom : top;
      canvas.drawRect(Rect.fromLTRB(x - 5, bodyTop, x + 5, bodyBottom), paint);
    }

    final arrowPaint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final arrow = Path()
      ..moveTo(size.width * 0.18, size.height * 0.78)
      ..lineTo(size.width * 0.39, size.height * 0.58)
      ..lineTo(size.width * 0.55, size.height * 0.64)
      ..lineTo(size.width * 0.79, size.height * 0.34)
      ..moveTo(size.width * 0.68, size.height * 0.34)
      ..lineTo(size.width * 0.79, size.height * 0.34)
      ..lineTo(size.width * 0.79, size.height * 0.46);
    canvas.drawPath(arrow, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          size.width * i / (values.length - 1),
          size.height -
              (range == 0 ? 0.5 : (values[i] - minValue) / range) *
                  (size.height - 4) -
              2,
        ),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
