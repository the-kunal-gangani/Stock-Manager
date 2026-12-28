import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'login_screen.dart';
import 'signup_screen.dart';
import 'splash_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: SplashColors.base,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                const Expanded(
                  child: SafeArea(bottom: false, child: _CoinStage()),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(28, 32, 28, 16),
                  decoration: const BoxDecoration(
                    color: SplashColors.glow,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(36),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your money,\nyour moves',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Trade and track NSE & BSE stocks with Stock Master.',
                          style: TextStyle(color: Colors.white70, fontSize: 15),
                        ),
                        const SizedBox(height: 28),
                        _DepthButton(
                          label: 'Get Started',
                          onTap: () => _open(context, const SignupScreen()),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: TextButton(
                            onPressed: () =>
                                _open(context, const LoginScreen()),
                            style: TextButton.styleFrom(
                              foregroundColor: SplashColors.accent,
                            ),
                            child: const Text('I already have an account'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoinStage extends StatefulWidget {
  const _CoinStage();

  @override
  State<_CoinStage> createState() => _CoinStageState();
}

class _CoinStageState extends State<_CoinStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 320,
          height: 320,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final wave = math.sin(_controller.value * 2 * math.pi);
              final bob = math.cos(_controller.value * 2 * math.pi) * 8;
              return Stack(
                alignment: Alignment.center,
                children: [
                  for (var i = 14; i >= 0; i--)
                    Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0015)
                        ..translateByDouble(0.0, bob, 0.0, 1.0)
                        ..rotateY(wave * 0.7)
                        ..translateByDouble(0.0, 0.0, i * 2.0, 1.0),
                      child: _CoinLayer(front: i == 0),
                    ),
                  Positioned(
                    top: 30 - bob,
                    left: 4,
                    child: const _Chip(Icons.swap_horiz_rounded, 'Trade'),
                  ),
                  Positioned(
                    top: 90 + bob,
                    right: 0,
                    child: const _Chip(Icons.visibility_rounded, 'Track'),
                  ),
                  Positioned(
                    bottom: 36 - bob,
                    left: 24,
                    child: const _Chip(Icons.trending_up_rounded, 'Grow'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CoinLayer extends StatelessWidget {
  const _CoinLayer({required this.front});

  final bool front;

  @override
  Widget build(BuildContext context) {
    final edge = Color.lerp(SplashColors.accent, Colors.black, 0.4)!;
    return Container(
      width: 180,
      height: 180,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: front ? SplashColors.accent : edge,
        border: front ? Border.all(color: edge, width: 10) : null,
      ),
      child: front
          ? const Text(
              '₹',
              style: TextStyle(
                color: SplashColors.base,
                fontSize: 100,
                fontWeight: FontWeight.w900,
              ),
            )
          : null,
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: SplashColors.glow,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: SplashColors.up, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DepthButton extends StatefulWidget {
  const _DepthButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_DepthButton> createState() => _DepthButtonState();
}

class _DepthButtonState extends State<_DepthButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: double.infinity,
          height: 56,
          alignment: Alignment.center,
          transform: Matrix4.translationValues(0, _down ? 5 : 0, 0),
          decoration: BoxDecoration(
            color: SplashColors.accent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Color.lerp(SplashColors.accent, Colors.black, 0.45)!,
                offset: Offset(0, _down ? 1 : 6),
              ),
            ],
          ),
          child: Text(
            widget.label,
            style: const TextStyle(
              color: SplashColors.base,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
