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
import '../../widgets/birthday_sheet.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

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
    if (name.isEmpty) return _toast(tr('Escribe tu nombre'));
    if (phone.isNotEmpty && !RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch(phone)) {
      return _toast(tr('Revisa tu teléfono (solo números, puede empezar con +)'));
    }
    setState(() => _saving = true);
    try {
      await ref.read(authServiceProvider).updateProfile({'full_name': name, 'phone': phone.isEmpty ? null : phone});
      _savedName = name;
      _savedPhone = phone;
      ref.invalidate(profileProvider);
      HapticFeedback.lightImpact();
      _toast(tr('Cambios guardados'));
    } catch (_) {
      _toast(tr('No se pudo guardar. Checa tu conexión.'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changeEmail(String current) async {
    final ctrl = TextEditingController(text: current);
    final email = await _askText(
      title: tr('Cambiar correo'),
      hint: tr('tu@correo.com'),
      helper: tr('Te enviaremos un enlace a la nueva dirección para confirmarla.'),
      controller: ctrl,
      keyboard: TextInputType.emailAddress,
      action: tr('Enviar enlace'),
    );
    if (email == null || email == current) return;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return _toast(tr('Ese correo no es válido'));
    try {
      await SupabaseService.auth.updateUser(UserAttributes(email: email));
      _toast(tr('Revisa {0} para confirmar el cambio', [email]));
    } catch (e) {
      _toast(authErrorEs(e));
    }
  }

  Future<void> _changePassword() async {
    final ctrl = TextEditingController();
    final pw = await _askText(
      title: tr('Nueva contraseña'),
      hint: tr('Mínimo 8 caracteres'),
      helper: tr('Usa una contraseña que no uses en otras apps o páginas.'),
      controller: ctrl,
      obscure: true,
      action: tr('Guardar contraseña'),
    );
    if (pw == null) return;
    if (pw.length < 8) return _toast(tr('La contraseña necesita al menos 8 caracteres'));
    try {
      await SupabaseService.auth.updateUser(UserAttributes(password: pw));
      _toast(tr('Contraseña actualizada'));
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
        padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 8, 20, 36),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SoftIconButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => context.canPop() ? context.pop() : context.go('/consumer/profile'),
            ),
          ),
          const SizedBox(height: 18),
          Text(tr('Ajustes de'), style: Soft.hello),
          Text(tr('Tu cuenta'), style: Soft.display),
          const SizedBox(height: 18),

          // ── Identity ─────────────────────────────────────────────────
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: Soft.ink, shape: BoxShape.circle),
                child: Text(initial,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_savedName.isEmpty ? tr('Sin nombre') : _savedName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700, color: Soft.ink, letterSpacing: -0.3)),
                    if (email.isNotEmpty)
                      Text(email, maxLines: 1, overflow: TextOverflow.ellipsis, style: Soft.label),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 26),
          Text(tr('Información personal'), style: Soft.section),
          const SizedBox(height: 12),
          _Label(tr('Nombre')),
          _Field(controller: _name, hint: tr('Tu nombre'), onChanged: (_) => setState(() {}), caps: true),
          const SizedBox(height: 12),
          _Label(tr('Teléfono (opcional)')),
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
                    padding: const EdgeInsets.only(top: 14),
                    child: _PrimaryButton(label: tr('Guardar cambios'), busy: _saving, onTap: _save),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 14),
          _Group(children: [
            _Row(icon: Icons.alternate_email_rounded, label: tr('Correo'), caption: email, onTap: () => _changeEmail(email)),
            _Row(icon: Icons.lock_outline_rounded, label: tr('Contraseña'), caption: tr('Cambiar contraseña'), onTap: _changePassword),
          ]),

          const SizedBox(height: 26),
          Text(tr('Tus ofertas'), style: Soft.section),
          const SizedBox(height: 10),
          _Group(children: [
            _Row(
              icon: Icons.cake_outlined,
              label: tr('Cumpleaños'),
              caption: birthdayLabel(profile) ?? tr('Agrégalo y recibe regalos en tu cumple'),
              onTap: () async {
                if (birthdayLocked(profile)) {
                  _toast(tr('Solo puedes cambiar tu cumpleaños una vez al año'));
                  return;
                }
                if (await askBirthday(context, ref) && mounted) _toast(tr('Cumpleaños guardado'));
              },
            ),
            _Row(
              icon: Icons.location_on_outlined,
              label: tr('Ciudad'),
              caption: city == null ? tr('Elige tu ciudad') : '${city.name} · ${city.countryName}',
              onTap: () => context.push('/setup?edit=1'),
            ),
            _Row(
              icon: Icons.translate_rounded,
              label: tr('Idioma'),
              caption: appLang.name,
              onTap: () => showLanguagePicker(context),
            ),
            _Row(
              icon: Icons.favorite_border_rounded,
              label: tr('Intereses'),
              caption: interests.isEmpty ? tr('Todas las ofertas') : interests.join(', '),
              onTap: () => context.push('/setup?edit=1&step=1'),
            ),
            _Row(
              icon: Icons.notifications_none_rounded,
              label: tr('Notificaciones y ubicación'),
              caption: tr('Cámbialo en los ajustes de tu cel'),
              onTap: () => openAppSettings(),
            ),
          ]),

          const SizedBox(height: 26),
          Text(tr('Ayuda'), style: Soft.section),
          const SizedBox(height: 10),
          _Group(children: [
            _Row(
              icon: Icons.support_agent_rounded,
              label: tr('Ayuda y soporte'),
              caption: tr('Preguntas frecuentes y contacto'),
              onTap: () => context.push('/support'),
            ),
          ]),

          const SizedBox(height: 26),
          Text(tr('Legal'), style: Soft.section),
          const SizedBox(height: 10),
          _Group(children: [
            _Row(
                icon: Icons.privacy_tip_outlined,
                label: tr('Aviso de privacidad'),
                caption: tr('Cómo cuidamos tus datos'),
                onTap: () => openLegal(context, 'privacidad')),
            _Row(
                icon: Icons.description_outlined,
                label: tr('Términos y condiciones'),
                caption: tr('Reglas del servicio'),
                onTap: () => openLegal(context, 'terminos')),
          ]),

          const SizedBox(height: 26),
          _Group(children: [
            _Row(
              icon: Icons.logout_rounded,
              label: tr('Cerrar sesión'),
              chevron: false,
              onTap: () async {
                await ref.read(authServiceProvider).signOut();
                if (context.mounted) context.go('/auth/login');
              },
            ),
            _Row(
              icon: Icons.delete_outline_rounded,
              label: tr('Eliminar cuenta'),
              color: const Color(0xFFE5484D),
              chevron: false,
              onTap: () => confirmDeleteAccount(context, ref),
            ),
          ]),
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
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none);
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
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Soft.ink, width: 1.2),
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
      height: 52,
      child: ElevatedButton(
        onPressed: busy ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Soft.ink,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Soft.ink.withOpacity(0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: busy
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
            : Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
      ),
    );
  }
}

/// White list with a hairline border, rows split by thin dividers (same as Perfil).
class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Soft.line), borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.white,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, indent: 52, color: Soft.line),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? caption;
  final VoidCallback onTap;
  final Color? color;
  final bool chevron;
  const _Row({required this.icon, required this.label, this.caption, required this.onTap, this.color, this.chevron = true});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 10, 13),
        child: Row(
          children: [
            Icon(icon, color: color ?? Soft.ink, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: 'Jakarta', fontSize: 14.5, fontWeight: FontWeight.w500, color: color ?? Soft.ink)),
                  if (caption != null && caption!.isNotEmpty)
                    Text(caption!, maxLines: 1, overflow: TextOverflow.ellipsis, style: Soft.label),
                ],
              ),
            ),
            if (chevron) const Icon(Icons.chevron_right_rounded, color: Soft.muted),
          ],
        ),
      ),
    );
  }
}
