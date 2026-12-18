import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../widgets/auth_hero.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/confirm_email_sheet.dart';
import '../../widgets/account_actions.dart';
import '../../widgets/social_sign_in.dart';
import 'package:promofy/config/i18n.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final authService = ref.read(authServiceProvider);
      final email = _emailController.text.trim();
      final res = await authService.signUp(
        email: email,
        password: _passwordController.text,
        fullName: _nameController.text.trim(),
      );
      if (!mounted) return;
      if (res.session != null) {
        context.go('/auth/role-select');
      } else {
        // The project asks new accounts to confirm their email first. With the
        // code from the email they are signed in right away (the router then
        // takes them on); otherwise they sign in once they have used the link.
        final confirmed = await showConfirmEmailSheet(context, email: email);
        if (mounted && !confirmed) context.go('/auth/login?email=${Uri.encodeQueryComponent(email)}');
      }
    } catch (e) {
      setState(() => _error = authErrorEs(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // With Google or Facebook the account is created on first use; the router
  // then takes the new user on (welcome, city and interests), as after sign-in.
  Future<void> _signUpWithGoogle() async {
    setState(() => _error = null);
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) setState(() => _error = tr('No se pudo crear la cuenta con Google. Vuelve a intentarlo.'));
    }
  }

  Future<void> _signUpWithFacebook() async {
    setState(() => _error = null);
    try {
      await ref.read(authServiceProvider).signInWithFacebook();
    } catch (e) {
      if (mounted) setState(() => _error = tr('No se pudo crear la cuenta con Facebook. Vuelve a intentarlo.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Short phones get tighter spacing so every button stays on screen.
    final tight = AuthScaffold.compact(context) && !AuthScaffold.wide(context);
    final fieldPadding = tight ? const EdgeInsets.symmetric(horizontal: 16, vertical: 13) : null;
    const small = TextStyle(fontFamily: 'Jakarta', fontSize: 11.5, color: AppTheme.textLight, height: 1.4);
    return AuthScaffold(
      title: tr('Ahorra lana '),
      highlight: tr('desde hoy'),
      sheetTitle: tr('Crea tu cuenta'),
      sheetSubtitle: tr('Es gratis y de volada: te toma un minuto.'),
      clip: 5,
      onBack: () => context.go('/auth/login'),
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
                          const Icon(Icons.error_outline_rounded, color: AppTheme.errorColor, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                fontFamily: 'Jakarta',
                                color: AppTheme.errorColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 300.ms).shakeX(),

                  // Quickest way in: Google or Facebook
                  SocialSignInRow(
                    height: tight ? 46 : 50,
                    onGoogle: _signUpWithGoogle,
                    onFacebook: _signUpWithFacebook,
                  ).animate().fadeIn(delay: 40.ms, duration: 400.ms),

                  SizedBox(height: tight ? 12 : 16),
                  OrDivider(tr('o con tu correo')).animate().fadeIn(delay: 60.ms, duration: 400.ms),
                  SizedBox(height: tight ? 12 : 16),

                  // Full Name
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: tr('Nombre completo'),
                      contentPadding: fieldPadding,
                      prefixIcon: Icon(Icons.person_outline_rounded, color: AppTheme.textLight, size: 20),
                    ),
                    validator: (v) => v == null || v.isEmpty ? tr('El nombre es obligatorio') : null,
                  )
                      .animate()
                      .fadeIn(delay: 80.ms, duration: 400.ms)
                      .slideY(begin: 0.15, end: 0, delay: 80.ms, duration: 400.ms),

                  SizedBox(height: tight ? 10 : 12),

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
                      .fadeIn(delay: 140.ms, duration: 400.ms)
                      .slideY(begin: 0.15, end: 0, delay: 140.ms, duration: 400.ms),

                  SizedBox(height: tight ? 10 : 12),

                  // Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      hintText: tr('Contraseña'),
                      contentPadding: fieldPadding,
                      prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppTheme.textLight, size: 20),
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
                      .fadeIn(delay: 200.ms, duration: 400.ms)
                      .slideY(begin: 0.15, end: 0, delay: 200.ms, duration: 400.ms),

                  SizedBox(height: tight ? 10 : 12),

                  // Confirm Password
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirm,
                    decoration: InputDecoration(
                      hintText: tr('Confirmar contraseña'),
                      contentPadding: fieldPadding,
                      prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppTheme.textLight, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppTheme.textLight,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                    validator: (v) {
                      if (v != _passwordController.text) {
                        return tr('Las contraseñas no coinciden');
                      }
                      return null;
                    },
                  )
                      .animate()
                      .fadeIn(delay: 260.ms, duration: 400.ms)
                      .slideY(begin: 0.15, end: 0, delay: 260.ms, duration: 400.ms),

                  SizedBox(height: tight ? 14 : 18),

                  // Create Account button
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
                        onPressed: _isLoading ? null : _signUp,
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
                                tr('Crear cuenta'),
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
                      .fadeIn(delay: 320.ms, duration: 400.ms)
                      .slideY(begin: 0.15, end: 0, delay: 320.ms, duration: 400.ms),

                  SizedBox(height: tight ? 10 : 12),

                  // Terms note, on one or two short lines
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(tr('Al crear una cuenta aceptas los '), style: small),
                      _InlineLink(label: tr('Términos'), onTap: () => openLegal(context, 'terminos')),
                      Text(tr(' y el '), style: small),
                      _InlineLink(label: tr('Aviso de privacidad'), onTap: () => openLegal(context, 'privacidad')),
                    ],
                  ).animate().fadeIn(delay: 380.ms, duration: 400.ms),

                  SizedBox(height: tight ? 8 : 10),

                  // Sign In link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        tr('¿Ya tienes cuenta? '),
                        style: TextStyle(
                          fontFamily: 'Jakarta',
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => context.go('/auth/login'),
                        child: Text(
                          tr('Iniciar sesión'),
                          style: TextStyle(
                            fontFamily: 'Jakarta',
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ).animate().fadeIn(delay: 420.ms, duration: 400.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _InlineLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(label,
            style: const TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 11.5,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryColor)),
      ),
    );
  }
}
