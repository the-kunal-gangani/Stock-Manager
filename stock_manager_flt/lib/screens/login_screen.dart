import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/widgets/auth_widgets.dart'
    show showAuthError, validateEmail, validatePassword;
import '../repositories/auth_repository.dart';
import '../services/auth_service.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';
import 'splash_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.authRepository = const AuthService()});

  final AuthRepository authRepository;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await widget.authRepository.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (mounted) showAuthError(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon, [Widget? suffix]) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 1.5),
    );

    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white60),
      floatingLabelStyle: const TextStyle(color: SplashColors.accent),
      prefixIcon: Icon(icon, color: SplashColors.accent),
      suffixIcon: suffix,
      filled: true,
      fillColor: SplashColors.glow.withValues(alpha: 0.6),
      enabledBorder: border(Colors.white12),
      focusedBorder: border(SplashColors.accent),
      errorBorder: border(SplashColors.down),
      focusedErrorBorder: border(SplashColors.down),
      errorStyle: const TextStyle(color: SplashColors.down),
    );
  }

  Widget _lockBadge() {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _isLoading ? 0.6 : -0.45),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        builder: (context, angle, _) => SizedBox(
          width: 140,
          height: 140,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 10; i >= 0; i--)
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0015)
                    ..rotateX(0.2)
                    ..rotateY(angle)
                    ..translateByDouble(0.0, 0.0, i * 2.0, 1.0),
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: i == 0
                          ? SplashColors.accent
                          : Color.lerp(SplashColors.accent, Colors.black, 0.45),
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: i == 0
                        ? Icon(
                            _isLoading
                                ? Icons.lock_open_rounded
                                : Icons.lock_rounded,
                            size: 56,
                            color: SplashColors.base,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                      const SizedBox(height: 16),
                      _lockBadge(),
                      const SizedBox(height: 28),
                      const Text(
                        'Welcome back',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Sign in to continue to your market dashboard.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 30),
                      TextFormField(
                        controller: _emailController,
                        validator: validateEmail,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(color: Colors.white),
                        cursorColor: SplashColors.accent,
                        decoration: _decoration(
                          'Email',
                          Icons.mail_outline_rounded,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        validator: validatePassword,
                        obscureText: _obscurePassword,
                        style: const TextStyle(color: Colors.white),
                        cursorColor: SplashColors.accent,
                        decoration: _decoration(
                          'Password',
                          Icons.lock_outline_rounded,
                          IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            color: Colors.white60,
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(
                                value: _rememberMe,
                                activeColor: SplashColors.accent,
                                checkColor: SplashColors.base,
                                side: const BorderSide(
                                  color: Colors.white54,
                                  width: 2,
                                ),
                                onChanged: (value) => setState(
                                  () => _rememberMe = value ?? false,
                                ),
                              ),
                              const Text(
                                'Remember Me',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ForgotPasswordScreen(
                                  authRepository: widget.authRepository,
                                ),
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: SplashColors.accent,
                            ),
                            child: const Text('Forgot Password?'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _signIn,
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
                              : const Text(
                                  'Sign In',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            "Don't have an account?",
                            style: TextStyle(color: Colors.white60),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SignupScreen(
                                  authRepository: widget.authRepository,
                                ),
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: SplashColors.accent,
                            ),
                            child: const Text('Sign Up'),
                          ),
                        ],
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
