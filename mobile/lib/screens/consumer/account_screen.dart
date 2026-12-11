import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/es.dart';
import '../../providers/auth_provider.dart';
import '../../providers/prefs_provider.dart';
import '../../services/auth_service.dart';
import '../../services/supabase_service.dart';
import '../../widgets/account_actions.dart';
import '../../widgets/soft_ui.dart';

/// "Tu cuenta": personal details, city and interests, password, notifications,
/// legal and account deletion — everything a person can change about themselves.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _savedName = '';
  String _savedPhone = '';
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool get _dirty => _name.text.trim() != _savedName || _phone.text.trim() != _savedPhone;

  void _load(Map<String, dynamic>? profile) {
    if (_loaded || profile == null) return;
    _loaded = true;
    _savedName = (profile['full_name'] ?? '').toString().trim();
    _savedPhone = (profile['phone'] ?? '').toString().trim();
    _name.text = _savedName;
    _phone.text = _savedPhone;
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text, style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500)),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.isEmpty) return _toast('Escribe tu nombre');
    if (phone.isNotEmpty && !RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch(phone)) {
      return _toast('Revisa tu teléfono (solo números, puede empezar con +)');
    }
    setState(() => _saving = true);
    try {
      await ref.read(authServiceProvider).updateProfile({'full_name': name, 'phone': phone.isEmpty ? null : phone});
      _savedName = name;
      _savedPhone = phone;
      ref.invalidate(profileProvider);
      HapticFeedback.lightImpact();
      _toast('Cambios guardados');
    } catch (_) {
      _toast('No se pudo guardar. Revisa tu conexión.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changeEmail(String current) async {
    final ctrl = TextEditingController(text: current);
    final email = await _askText(
      title: 'Cambiar correo',
      hint: 'tu@correo.com',
      helper: 'Te enviaremos un enlace a la nueva dirección para confirmarla.',
      controller: ctrl,
      keyboard: TextInputType.emailAddress,
      action: 'Enviar enlace',
    );
    if (email == null || email == current) return;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return _toast('Ese correo no es válido');
    try {
      await SupabaseService.auth.updateUser(UserAttributes(email: email));
      _toast('Revisa $email para confirmar el cambio');
    } catch (e) {
      _toast(authErrorEs(e));
    }
  }

  Future<void> _changePassword() async {
    final ctrl = TextEditingController();
    final pw = await _askText(
      title: 'Nueva contraseña',
      hint: 'Mínimo 8 caracteres',
      helper: 'Usa una contraseña que no uses en otros sitios.',
      controller: ctrl,
      obscure: true,
      action: 'Guardar contraseña',
    );
    if (pw == null) return;
    if (pw.length < 8) return _toast('La contraseña necesita al menos 8 caracteres');
    try {
      await SupabaseService.auth.updateUser(UserAttributes(password: pw));
      _toast('Contraseña actualizada');
    } catch (e) {
      _toast(authErrorEs(e));
    }
  }

  Future<String?> _askText({
    required String title,
    required String hint,
    required String helper,
    required TextEditingController controller,
    required String action,
    TextInputType keyboard = TextInputType.text,
    bool obscure = false,
  }) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Soft.section),
            const SizedBox(height: 6),
            Text(helper, style: Soft.label),
            const SizedBox(height: 16),
            _Field(controller: controller, hint: hint, keyboard: keyboard, obscure: obscure, autofocus: true),
            const SizedBox(height: 16),
            _PrimaryButton(label: action, onTap: () => Navigator.pop(ctx, controller.text.trim())),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    _load(profile);
    final user = ref.watch(currentUserProvider);
    final prefs = ref.watch(userPrefsProvider);
    final email = user?.email ?? '';
    final city = prefs.cityInfo;
    final interests = prefs.interests.map((i) => Es.categories[i] ?? i).toList();
    final initial = (_name.text.trim().isNotEmpty ? _name.text.trim() : (email.isNotEmpty ? email : '?'))[0].toUpperCase();

    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 14, 24, 40),
        children: [
          Row(
            children: [
              SoftIconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => context.canPop() ? context.pop() : context.go('/consumer/profile'),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 26),
          const Text('Ajustes de', style: Soft.hello),
          const Text('tu cuenta', style: Soft.display),
          const SizedBox(height: 24),

          // Identity card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: Soft.brandGradient,
              borderRadius: BorderRadius.circular(26),
              boxShadow: Soft.brandGlow,
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(18)),
                  child: Text(initial,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_savedName.isEmpty ? 'Sin nombre' : _savedName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.3)),
                      const SizedBox(height: 2),
                      Text(email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Colors.white.withOpacity(0.8))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),
          const Text('Información personal', style: Soft.section),
          const SizedBox(height: 12),
          _Label('Nombre'),
          _Field(controller: _name, hint: 'Tu nombre', onChanged: (_) => setState(() {}), caps: true),
          const SizedBox(height: 14),
          _Label('Teléfono (opcional)'),
          _Field(
            controller: _phone,
            hint: '+52 55 1234 5678',
            keyboard: TextInputType.phone,
            onChanged: (_) => setState(() {}),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _dirty
                ? Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: _PrimaryButton(label: 'Guardar cambios', busy: _saving, onTap: _save),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 14),
          _Row(icon: Icons.alternate_email_rounded, label: 'Correo', value: email, onTap: () => _changeEmail(email)),
          _Row(icon: Icons.lock_outline_rounded, label: 'Contraseña', value: 'Cambiar contraseña', onTap: _changePassword),

          const SizedBox(height: 26),
          const Text('Tus ofertas', style: Soft.section),
          const SizedBox(height: 12),
          _Row(
            icon: Icons.location_on_outlined,
            label: 'Ciudad',
            value: city == null ? 'Elige tu ciudad' : '${city.name} · ${city.countryName}',
            onTap: () => context.push('/setup?edit=1'),
          ),
          _Row(
            icon: Icons.favorite_border_rounded,
            label: 'Intereses',
            value: interests.isEmpty ? 'Todas las ofertas' : interests.join(', '),
            onTap: () => context.push('/setup?edit=1&step=1'),
          ),
          _Row(
            icon: Icons.notifications_none_rounded,
            label: 'Notificaciones y ubicación',
            value: 'Gestionar en los ajustes del teléfono',
            onTap: () => openAppSettings(),
          ),

          const SizedBox(height: 26),
          const Text('Legal', style: Soft.section),
          const SizedBox(height: 12),
          _Row(icon: Icons.privacy_tip_outlined, label: 'Aviso de privacidad', value: 'Cómo cuidamos tus datos',
              onTap: () => openLegal(context, 'privacidad')),
          _Row(icon: Icons.description_outlined, label: 'Términos y condiciones', value: 'Reglas del servicio',
              onTap: () => openLegal(context, 'terminos')),

          const SizedBox(height: 26),
          SizedBox(
            height: 56,
            child: OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authServiceProvider).signOut();
                if (context.mounted) context.go('/auth/login');
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Soft.ink,
                side: const BorderSide(color: Color(0xFFE1E4EA), width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              icon: const Icon(Icons.logout_rounded, size: 19),
              label: const Text('Cerrar sesión',
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: () => confirmDeleteAccount(context, ref),
              style: TextButton.styleFrom(foregroundColor: const Color(0xFFE5484D)),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Eliminar cuenta',
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontFamily: 'Jakarta', fontSize: 12.5, fontWeight: FontWeight.w600, color: Soft.muted, letterSpacing: 0.1)),
      );
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboard;
  final bool obscure;
  final bool autofocus;
  final bool caps;
  final ValueChanged<String>? onChanged;

  const _Field({
    required this.controller,
    required this.hint,
    this.keyboard = TextInputType.text,
    this.obscure = false,
    this.autofocus = false,
    this.caps = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none);
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      obscureText: obscure,
      autofocus: autofocus,
      onChanged: onChanged,
      textCapitalization: caps ? TextCapitalization.words : TextCapitalization.none,
      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15.5, fontWeight: FontWeight.w500, color: Soft.ink),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontFamily: 'Jakarta', color: Soft.muted, fontWeight: FontWeight.w400),
        filled: true,
        fillColor: Soft.grey,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Soft.brand.withOpacity(0.5), width: 1.4),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool busy;
  const _PrimaryButton({required this.label, required this.onTap, this.busy = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: Soft.brandGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: Soft.brandGlow,
        ),
        child: ElevatedButton(
          onPressed: busy ? null : onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          child: busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Text(label,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15.5, fontWeight: FontWeight.w600, color: Colors.white)),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  const _Row({required this.icon, required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Soft.grey,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon, color: Soft.brand, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: const TextStyle(
                              fontFamily: 'Jakarta', fontSize: 14.5, fontWeight: FontWeight.w600, color: Soft.ink, letterSpacing: -0.1)),
                      const SizedBox(height: 1),
                      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: Soft.label),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Soft.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
