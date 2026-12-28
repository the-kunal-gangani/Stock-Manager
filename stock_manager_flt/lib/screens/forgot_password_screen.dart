import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/widgets/auth_widgets.dart' show showAuthError, validateEmail;
import '../repositories/auth_repository.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.authRepository = const AuthService(),
  });

  final AuthRepository authRepository;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await widget.authRepository.sendPasswordReset(
        email: _emailController.text.trim(),
      );
      if (mounted) {
        setState(() => _sent = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Check your email for a password reset link.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) showAuthError(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _backToLogin() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(authRepository: widget.authRepository),
      ),
    );
  }

  Widget _envelope() {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _sent ? 1 : 0),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) {
        final flipped = t > 0.5;
        final angle = t * math.pi - (flipped ? math.pi : 0) - 0.25;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateX(0.18)
            ..rotateY(angle),
          child: Container(
            width: 180,
            height: 124,
            decoration: BoxDecoration(
              color: flipped ? SplashColors.up : SplashColors.accent,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Color.lerp(
                    flipped ? SplashColors.up : SplashColors.accent,
                    Colors.black,
                    0.55,
                  )!,
                  offset: const Offset(9, 10),
                ),
              ],
            ),
            child: Icon(
              flipped ? Icons.mark_email_read_rounded : Icons.email_rounded,
              size: 68,
              color: SplashColors.base,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 1.5),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: SplashColors.base,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: BackButton(color: Colors.white),
                      ),
                      const SizedBox(height: 48),
                      _envelope(),
                      const SizedBox(height: 44),
                      Text(
                        _sent ? 'Check your email' : 'Forgot password?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _sent ? 'Open the reset link we sent, then sign in.' : 'Enter your email and we’ll send you a reset link.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 30),
                      TextFormField(
                        controller: _emailController,
                        validator: validateEmail,
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (_) {
                          if (_sent) setState(() => _sent = false);
                        },
                        style: const TextStyle(color: Colors.white),
                        cursorColor: SplashColors.accent,
                        decoration: InputDecoration(
                          labelText: 'Email',
                          labelStyle: const TextStyle(color: Colors.white60),
                          floatingLabelStyle: const TextStyle(
                            color: SplashColors.accent,
                          ),
                          prefixIcon: const Icon(
                            Icons.mail_outline_rounded,
                            color: SplashColors.accent,
                          ),
                          filled: true,
                          fillColor: SplashColors.glow.withValues(alpha: 0.6),
                          enabledBorder: border(Colors.white12),
                          focusedBorder: border(SplashColors.accent),
                          errorBorder: border(SplashColors.down),
                          focusedErrorBorder: border(SplashColors.down),
                          errorStyle: const TextStyle(color: SplashColors.down),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _sendResetLink,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SplashColors.accent,
                            foregroundColor: SplashColors.base,
                            disabledBackgroundColor: SplashColors.accent
                                .withValues(alpha: 0.5),
                            elevation: 8,
                            shadowColor: SplashColors.accent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 21,
                                  height: 21,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: SplashColors.base,
                                  ),
                                )
                              : Text(
                                  _sent ? 'Send Again' : 'Send Reset Link',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextButton.icon(
                        onPressed: _backToLogin,
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Back to Login'),
                        style: TextButton.styleFrom(
                          foregroundColor: SplashColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
