import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'welcome_screen.dart';

abstract final class SplashColors {
  static const glow = Color(0xFF2E1760);
  static const base = Color(0xFF0B0418);
  static const accent = Color(0xFFFFC857);
  static const up = Color(0xFF2EE6C5);
  static const down = Color(0xFFFF5C8A);
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _showWelcome = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
      animationBehavior: AnimationBehavior.preserve,
    );
    _controller.forward().whenComplete(_openWelcome);
  }

  void _openWelcome() {
    if (!mounted) return;
    setState(() => _showWelcome = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _interval(double begin, double end, [Curve curve = Curves.linear]) {
    final t = ((_controller.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    if (_showWelcome) return const WelcomeScreen();

    final depthColor = Color.lerp(SplashColors.accent, Colors.black, 0.55)!;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.25),
              radius: 1.1,
              colors: [SplashColors.glow, SplashColors.base],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final title = _interval(0.35, 0.7, Curves.easeOutCubic);
                return Column(
                  children: [
                    Expanded(
                      flex: 3,
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: MarketPainter(_controller.value),
                      ),
                    ),
                    Opacity(
                      opacity: title,
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0018)
                          ..rotateX((1 - title) * 1.3),
                        child: Text(
                          'Stock Master',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.5,
                            shadows: [
                              for (var i = 6; i > 0; i--)
                                Shadow(
                                  offset: Offset(0, i.toDouble()),
                                  color: depthColor,
                                ),
                              const Shadow(
                                offset: Offset(0, 14),
                                blurRadius: 22,
                                color: Colors.black54,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Opacity(
                      opacity: _interval(0.55, 0.8),
                      child: const Text(
                        'Trade. Track. Grow.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 140,
                      child: LinearProgressIndicator(
                        value: _controller.value,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(4),
                        color: SplashColors.accent,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                    const SizedBox(height: 34),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Point {
  const _Point(this.offset, this.depth);

  final Offset offset;
  final double depth;
}

class MarketPainter extends CustomPainter {
  MarketPainter(this.progress);

  final double progress;

  static const _candles = <(double, double, double, double)>[
    (30, 70, 15, 90),
    (70, 52, 40, 85),
    (52, 105, 45, 120),
    (105, 135, 90, 155),
    (135, 112, 98, 150),
    (112, 165, 105, 180),
    (165, 205, 150, 225),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width / 340, size.height / 320);
    final turn = Curves.easeOutCubic.transform(progress);
    final yaw = -0.95 + turn * 0.6;
    const pitch = 0.3;

    _Point project(double x, double y, double z) {
      final rx = x * math.cos(yaw) - z * math.sin(yaw);
      final rz = x * math.sin(yaw) + z * math.cos(yaw);
      final ry = y * math.cos(pitch) + rz * math.sin(pitch);
      final depth = rz * math.cos(pitch) - y * math.sin(pitch);
      final scale = 700 / (700 + depth) * unit;
      return _Point(
        Offset(
          size.width / 2 + rx * scale,
          size.height / 2 + (105 * unit) - ry * scale,
        ),
        depth,
      );
    }

    final grid = Paint()
      ..color = SplashColors.accent.withValues(alpha: 0.22)
      ..strokeWidth = 1;
    for (var i = -4; i <= 4; i++) {
      canvas.drawLine(
        project(i * 40.0, 0, -100).offset,
        project(i * 40.0, 0, 100).offset,
        grid,
      );
    }
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(
        project(-160, 0, i * 50.0).offset,
        project(160, 0, i * 50.0).offset,
        grid,
      );
    }

    double rise(int i) {
      final t = ((progress - i * 0.06) / 0.4).clamp(0.0, 1.0);
      return Curves.easeOutBack.transform(t);
    }

    final order = List.generate(_candles.length, (i) => i)
      ..sort(
        (a, b) => project(
          (b - 3) * 42.0,
          0,
          0,
        ).depth.compareTo(project((a - 3) * 42.0, 0, 0).depth),
      );

    for (final i in order) {
      final grow = rise(i);
      if (grow <= 0) continue;
      final (open, close, low, high) = _candles[i];
      final x = (i - 3) * 42.0;
      final color = close >= open ? SplashColors.up : SplashColors.down;
      final bottom = math.min(open, close) * grow;
      final top = math.max(open, close) * grow;
      final wick = Paint()
        ..color = color
        ..strokeWidth = 3 * unit
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        project(x, low * grow, 0).offset,
        project(x, bottom, 0).offset,
        wick,
      );
      _drawBox(canvas, project, x, bottom, top, color);
      canvas.drawLine(
        project(x, top, 0).offset,
        project(x, high * grow, 0).offset,
        wick,
      );
    }

    final trend = Path();
    for (var i = 0; i < _candles.length; i++) {
      final point = project((i - 3) * 42.0, _candles[i].$4 + 18, 0).offset;
      i == 0
          ? trend.moveTo(point.dx, point.dy)
          : trend.lineTo(point.dx, point.dy);
    }
    final drawn = ((progress - 0.45) / 0.4).clamp(0.0, 1.0);
    for (final metric in trend.computeMetrics()) {
      final line = metric.extractPath(0, metric.length * drawn);
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9 * unit
          ..color = SplashColors.accent.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * unit
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
    }
  }

  void _drawBox(
    Canvas canvas,
    _Point Function(double, double, double) project,
    double x,
    double bottom,
    double top,
    Color color,
  ) {
    const half = 13.0;
    final p = [
      project(x - half, bottom, -half),
      project(x + half, bottom, -half),
      project(x + half, top, -half),
      project(x - half, top, -half),
      project(x - half, bottom, half),
      project(x + half, bottom, half),
      project(x + half, top, half),
      project(x - half, top, half),
    ];
    const faces = <(List<int>, double)>[
      ([0, 1, 2, 3], 0.05),
      ([5, 4, 7, 6], 0.5),
      ([4, 0, 3, 7], 0.35),
      ([1, 5, 6, 2], 0.45),
      ([3, 2, 6, 7], -0.3),
      ([4, 5, 1, 0], 0.6),
    ];
    double depth(List<int> face) =>
        face.fold(0.0, (sum, i) => sum + p[i].depth) / 4;
    final sorted = [...faces]
      ..sort((a, b) => depth(b.$1).compareTo(depth(a.$1)));

    for (final (points, shade) in sorted) {
      final path = Path()
        ..addPolygon([for (final i in points) p[i].offset], true);
      final fill = shade < 0
          ? Color.lerp(color, Colors.white, -shade)!
          : Color.lerp(color, Colors.black, shade)!;
      canvas.drawPath(path, Paint()..color = fill);
    }
  }

  @override
  bool shouldRepaint(MarketPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
