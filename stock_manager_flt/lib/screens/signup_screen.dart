import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/widgets/auth_widgets.dart'
    show showAuthError, validateEmail, validatePassword;
import '../repositories/auth_repository.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.authRepository = const AuthService()});

  final AuthRepository authRepository;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the Terms & Conditions.')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await widget.authRepository.signUp(
        fullName: _nameController.text.trim(),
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

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required FormFieldValidator<String> validator,
    TextInputType? keyboardType,
    bool obscure = false,
    VoidCallback? onToggle,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 1.5),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        cursorColor: SplashColors.accent,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white60),
          floatingLabelStyle: const TextStyle(color: SplashColors.accent),
          prefixIcon: Icon(icon, color: SplashColors.accent),
          suffixIcon: onToggle == null
              ? null
              : IconButton(
                  onPressed: onToggle,
                  color: Colors.white60,
                  icon: Icon(
                    obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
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
    );
  }

  Widget _memberCard() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: -1.3, end: -0.18),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutBack,
      builder: (context, angle, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0015)
          ..rotateX(0.08)
          ..rotateY(angle),
        child: child,
      ),
      child: Container(
        width: double.infinity,
        height: 150,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              SplashColors.accent,
              Color.lerp(SplashColors.accent, SplashColors.down, 0.55)!,
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Color.lerp(SplashColors.accent, Colors.black, 0.6)!,
              offset: const Offset(8, 9),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Stock Master',
                  style: TextStyle(
                    color: SplashColors.base,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Icon(Icons.candlestick_chart_rounded, color: SplashColors.base),
              ],
            ),
            const Spacer(),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _nameController,
              builder: (context, value, _) => Text(
                value.text.trim().isEmpty ? 'Your name' : value.text.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: SplashColors.base,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BackButton(color: Colors.white),
                      const SizedBox(height: 8),
                      _memberCard(),
                      const SizedBox(height: 34),
                      const Text(
                        'Create your account',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Start your journey in the Indian stock market.',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 22),
                      _field(
                        controller: _nameController,
                        label: 'Full Name',
                        icon: Icons.person_outline_rounded,
                        keyboardType: TextInputType.name,
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? 'Full name is required'
                            : null,
                      ),
                      _field(
                        controller: _emailController,
                        label: 'Email',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        validator: validateEmail,
                      ),
                      _field(
                        controller: _passwordController,
                        label: 'Password',
                        icon: Icons.lock_outline_rounded,
                        validator: validatePassword,
                        obscure: _obscurePassword,
                        onToggle: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      _field(
                        controller: _confirmController,
                        label: 'Confirm Password',
                        icon: Icons.lock_outline_rounded,
                        validator: (value) => value != _passwordController.text
                            ? 'Passwords do not match'
                            : null,
                        obscure: _obscureConfirm,
                        onToggle: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      CheckboxListTile(
                        value: _acceptedTerms,
                        onChanged: (value) =>
                            setState(() => _acceptedTerms = value ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: SplashColors.accent,
                        checkColor: SplashColors.base,
                        side: const BorderSide(color: Colors.white54, width: 2),
                        title: const Text(
                          'I agree to the Terms & Conditions',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _signUp,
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
                                  'Create Account',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'Already registered?',
                              style: TextStyle(color: Colors.white60),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => LoginScreen(
                                    authRepository: widget.authRepository,
                                  ),
                                ),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: SplashColors.accent,
                              ),
                              child: const Text('Sign In'),
                            ),
                          ],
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
