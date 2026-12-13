import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/app_mode.dart';
import '../../config/theme.dart';
import '../../widgets/auth_hero.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/confirm_email_sheet.dart';
import '../../widgets/forgot_password_sheet.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String? initialEmail;
  const LoginScreen({super.key, this.initialEmail});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _error;
  bool _needsConfirm = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null) _emailController.text = widget.initialEmail!;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Business owners go to their panel, unless they were using the
  /// customer side last time on this phone.
  void _goHome() {
    if (!mounted) return;
    final role = ref.read(userRoleProvider);
    if ((role == 'business_owner' || role == 'admin') && AppMode.last != 'consumer') {
      context.go('/business');
    } else {
      context.go('/consumer');
    }
  }

  Future<void> _forgotPassword() async {
    final changed = await showForgotPasswordSheet(context, email: _emailController.text.trim());
    if (!changed || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(authServiceProvider).ensureProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Listo! Ya cambiaste tu contraseña.')),
        );
      }
      _goHome();
    } catch (e) {
      if (mounted) setState(() => _error = authErrorEs(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
      _needsConfirm = false;
    });
    try {
      final authService = ref.read(authServiceProvider);
      await authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      await authService.ensureProfile();
      _goHome();
    } catch (e) {
      setState(() {
        _error = authErrorEs(e);
        _needsConfirm = e.toString().toLowerCase().contains('not confirmed');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    try {
      final authService = ref.read(authServiceProvider);
      await authService.signInWithGoogle();
    } catch (e) {
      setState(() => _error = 'No se pudo iniciar sesión con Google. Vuelve a intentarlo.');
    }
  }

  Future<void> _signInWithFacebook() async {
    try {
      await ref.read(authServiceProvider).signInWithFacebook();
    } catch (e) {
      setState(() => _error = 'No se pudo iniciar sesión con Facebook.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Short phones get tighter spacing so every button stays on screen.
    final tight = AuthScaffold.compact(context) && !AuthScaffold.wide(context);
    final fieldPadding = tight ? const EdgeInsets.symmetric(horizontal: 16, vertical: 13) : null;
    return AuthScaffold(
      title: 'Las ofertas de tu colonia, ',
      highlight: 'te esperan',
      sheetTitle: 'Inicia sesión',
      sheetSubtitle: 'Entra y checa las ofertas que tienes cerquita.',
      child: Column(
        children: [
          // ── Form ──────────────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.fromLTRB(24, tight ? 14 : 18, 24, tight ? 12 : 18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Error banner
                  if (_error != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.errorColor.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline_rounded, color: AppTheme.errorColor, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _error!,
                                  style: const TextStyle(
                                    fontFamily: 'Jakarta',
                                    color: AppTheme.errorColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (_needsConfirm)
                                  GestureDetector(
                                    onTap: () async {
                                      final email = _emailController.text.trim();
                                      try {
                                        await ref.read(authServiceProvider).resendConfirmation(email);
                                      } catch (_) {}
                                      if (!context.mounted) return;
                                      await showConfirmEmailSheet(context, email: email);
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.only(top: 6),
                                      child: Text('Reenviar correo de confirmación',
                                          style: TextStyle(
                                            fontFamily: 'Jakarta',
                                            color: AppTheme.primaryColor,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          )),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 300.ms).shakeX(duration: 400.ms),

                  // Email
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: 'Correo electrónico',
                      contentPadding: fieldPadding,
                      prefixIcon: Icon(Icons.email_outlined, color: AppTheme.textLight, size: 20),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'El correo es obligatorio';
                      if (!v.contains('@')) return 'Escribe un correo válido';
                      return null;
                    },
                  )
                      .animate()
                      .fadeIn(delay: 100.ms, duration: 400.ms)
                      .slideY(begin: 0.2, end: 0, delay: 100.ms, duration: 400.ms),

                  SizedBox(height: tight ? 10 : 12),

                  // Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      hintText: 'Contraseña',
                      contentPadding: fieldPadding,
                      prefixIcon: Icon(Icons.lock_outline_rounded, color: AppTheme.textLight, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppTheme.textLight,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'La contraseña es obligatoria';
                      if (v.length < 6) return 'Mínimo 6 caracteres';
                      return null;
                    },
                  )
                      .animate()
                      .fadeIn(delay: 180.ms, duration: 400.ms)
                      .slideY(begin: 0.2, end: 0, delay: 180.ms, duration: 400.ms),

                  // Forgot password
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading ? null : _forgotPassword,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        minimumSize: const Size(0, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        '¿Olvidaste tu contraseña?',
                        style: TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Sign In button
                  SizedBox(
                    height: tight ? 50 : 54,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: _isLoading ? null : AppTheme.primaryGradient,
                        color: _isLoading ? AppTheme.primaryColor.withOpacity(0.5) : null,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: _isLoading ? [] : AppTheme.floatingShadow,
                      ),
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _signIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Iniciar sesión',
                                style: TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 260.ms, duration: 400.ms)
                      .slideY(begin: 0.2, end: 0, delay: 260.ms, duration: 400.ms),

                  SizedBox(height: tight ? 14 : 20),

                  // Divider
                  Row(
                    children: [
                      Expanded(
                        child: Divider(color: AppTheme.dividerColor, thickness: 1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          'o entra con',
                          style: TextStyle(
                            fontFamily: 'Jakarta',
                            color: AppTheme.textLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(color: AppTheme.dividerColor, thickness: 1),
                      ),
                    ],
                  ).animate().fadeIn(delay: 320.ms, duration: 400.ms),

                  SizedBox(height: tight ? 12 : 16),

                  // Social buttons
                  Row(
                    children: [
                      Expanded(
                        child: _SocialButton(
                          icon: Icons.g_mobiledata,
                          label: 'Google',
                          height: tight ? 46 : 50,
                          color: const Color(0xFFDB4437),
                          onTap: _signInWithGoogle,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _SocialButton(
                          icon: Icons.facebook,
                          label: 'Facebook',
                          height: tight ? 46 : 50,
                          color: const Color(0xFF1877F2),
                          onTap: _signInWithFacebook,
                        ),
                      ),
                    ],
                  )
                      .animate()
                      .fadeIn(delay: 380.ms, duration: 400.ms)
                      .slideY(begin: 0.2, end: 0, delay: 380.ms, duration: 400.ms),

                  SizedBox(height: tight ? 14 : 20),

                  // Register link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '¿No tienes cuenta? ',
                        style: TextStyle(
                          fontFamily: 'Jakarta',
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => context.go('/auth/register'),
                        child: const Text(
                          'Regístrate',
                          style: TextStyle(
                            fontFamily: 'Jakarta',
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ).animate().fadeIn(delay: 440.ms, duration: 400.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final double height;

  const _SocialButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.dividerColor, width: 1.5),
          boxShadow: AppTheme.softShadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
