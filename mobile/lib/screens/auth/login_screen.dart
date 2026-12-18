import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/app_mode.dart';
import '../../config/theme.dart';
import '../../widgets/auth_hero.dart';
import '../../widgets/social_sign_in.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/confirm_email_sheet.dart';
import '../../widgets/forgot_password_sheet.dart';
import 'package:promofy/config/i18n.dart';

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
          SnackBar(content: Text(tr('¡Listo! Ya cambiaste tu contraseña.'))),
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

  bool _demoLoading = false;

  /// "Try it as a business": a throwaway demo business with sample data,
  /// made by the panel (/api/demo). No sign-up and no approval.
  Future<void> _tryDemo() async {
    setState(() {
      _demoLoading = true;
      _error = null;
    });
    try {
      final res = await http
          .post(
            Uri.parse('https://app.promofy.com.mx/api/demo'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'lang': appLang.code}),
          )
          .timeout(const Duration(seconds: 40));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200 || data['email'] == null) {
        throw StateError(res.statusCode == 429
            ? tr('Demasiadas demos desde aquí. Inténtalo en una hora.')
            : tr('No se pudo crear la demo. Inténtalo de nuevo.'));
      }
      final authService = ref.read(authServiceProvider);
      await authService.signIn(email: data['email'] as String, password: data['password'] as String);
      await authService.ensureProfile();
      AppMode.remember('business');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Demo lista: todo lo que ves son datos de ejemplo.'))),
      );
      context.go('/business');
    } catch (e) {
      if (mounted) {
        setState(() => _error = e is StateError ? e.message : tr('No se pudo crear la demo. Inténtalo de nuevo.'));
      }
    } finally {
      if (mounted) setState(() => _demoLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    try {
      final authService = ref.read(authServiceProvider);
      await authService.signInWithGoogle();
    } catch (e) {
      setState(() => _error = tr('No se pudo iniciar sesión con Google. Vuelve a intentarlo.'));
    }
  }

  Future<void> _signInWithFacebook() async {
    try {
      await ref.read(authServiceProvider).signInWithFacebook();
    } catch (e) {
      setState(() => _error = tr('No se pudo iniciar sesión con Facebook.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Short phones get tighter spacing so every button stays on screen.
    final tight = AuthScaffold.compact(context) && !AuthScaffold.wide(context);
    final fieldPadding = tight ? const EdgeInsets.symmetric(horizontal: 16, vertical: 13) : null;
    return AuthScaffold(
      title: tr('Las ofertas de tu colonia, '),
      highlight: tr('te esperan'),
      sheetTitle: tr('Inicia sesión'),
      sheetSubtitle: tr('Entra y checa las ofertas que tienes cerquita.'),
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
                                    child: Padding(
                                      padding: EdgeInsets.only(top: 6),
                                      child: Text(tr('Reenviar correo de confirmación'),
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
                      hintText: tr('Correo electrónico'),
                      contentPadding: fieldPadding,
                      prefixIcon: Icon(Icons.email_outlined, color: AppTheme.textLight, size: 20),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return tr('El correo es obligatorio');
                      if (!v.contains('@')) return tr('Escribe un correo válido');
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
                      hintText: tr('Contraseña'),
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
                      if (v == null || v.isEmpty) return tr('La contraseña es obligatoria');
                      if (v.length < 6) return tr('Mínimo 6 caracteres');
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
                      child: Text(
                        tr('¿Olvidaste tu contraseña?'),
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
                            : Text(
                                tr('Iniciar sesión'),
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
                  OrDivider(tr('o entra con')).animate().fadeIn(delay: 320.ms, duration: 400.ms),

                  SizedBox(height: tight ? 12 : 16),

                  // Social buttons
                  SocialSignInRow(
                    height: tight ? 46 : 50,
                    onGoogle: _signInWithGoogle,
                    onFacebook: _signInWithFacebook,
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
                        tr('¿No tienes cuenta? '),
                        style: TextStyle(
                          fontFamily: 'Jakarta',
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => context.go('/auth/register'),
                        child: Text(
                          tr('Regístrate'),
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

                  SizedBox(height: tight ? 6 : 10),

                  // Demo business: try the business side without signing up
                  TextButton.icon(
                    onPressed: _demoLoading || _isLoading ? null : _tryDemo,
                    icon: _demoLoading
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.storefront_outlined, size: 18),
                    label: Text(
                      tr(_demoLoading ? 'Preparando la demo…' : '¿Tienes un negocio? Prueba la demo'),
                      style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                  ).animate().fadeIn(delay: 480.ms, duration: 400.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
