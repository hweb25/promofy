import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';
import 'soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// Public legal pages (landing site).
const legalSite = 'https://promofy.com.mx';

Future<void> openLegal(BuildContext context, String page) async {
  final ok = await launchUrl(Uri.parse('$legalSite/$page/'), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(tr('Abre {0} en tu navegador', ['$legalSite/$page']), style: const TextStyle(fontFamily: 'Jakarta')),
      behavior: SnackBarBehavior.floating,
    ));
  }
}

/// "Privacidad · Términos" links.
class LegalLinks extends StatelessWidget {
  final Color color;
  const LegalLinks({super.key, this.color = Soft.muted});

  @override
  Widget build(BuildContext context) {
    TextButton link(String label, String page) => TextButton(
          onPressed: () => openLegal(context, page),
          style: TextButton.styleFrom(foregroundColor: color, padding: const EdgeInsets.symmetric(horizontal: 8)),
          child: Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, fontWeight: FontWeight.w500)),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        link(tr('Privacidad'), 'privacidad'),
        Text('·', style: TextStyle(color: color)),
        link(tr('Términos'), 'terminos'),
      ],
    );
  }
}

/// Change the name shown in the app ("Hola, …").
Future<void> showEditNameSheet(BuildContext context, WidgetRef ref, String current) async {
  final controller = TextEditingController(text: current);
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) {
      var busy = false;
      return StatefulBuilder(builder: (ctx, setState) {
        Future<void> save() async {
          final name = controller.text.trim();
          if (name.isEmpty || busy) return;
          setState(() => busy = true);
          try {
            await ref.read(authServiceProvider).updateProfile({'full_name': name});
            if (ctx.mounted) Navigator.pop(ctx, true);
          } catch (_) {
            setState(() => busy = false);
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                content: Text(tr('No se pudo guardar. Vuelve a intentarlo.'), style: TextStyle(fontFamily: 'Jakarta')),
              ));
            }
          }
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Tu nombre'), style: Soft.section),
              const SizedBox(height: 6),
              Text(tr('Así te saludamos en la app.'), style: Soft.label),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                maxLength: 40,
                onSubmitted: (_) => save(),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16),
                decoration: InputDecoration(
                  hintText: tr('Ej. Ana'),
                  filled: true,
                  fillColor: Soft.grey,
                  counterText: '',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: busy ? null : save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Soft.brand,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: busy
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : const Text('Guardar', style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        );
      });
    },
  );
  controller.dispose();
  if (saved == true) ref.invalidate(profileProvider);
}

/// Delete the account (required by Apple and Google). Asks first.
Future<void> confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: const Color(0xFFFFE8E8), borderRadius: BorderRadius.circular(22)),
            child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE5484D), size: 30),
          ),
          const SizedBox(height: 16),
          Text(tr('¿Eliminar tu cuenta?'), style: Soft.section, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            tr('Se borran tu perfil, tus cupones y, si tienes un negocio, el negocio y sus ofertas. No se puede deshacer.'),
            style: Soft.label,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE5484D),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: Text(tr('Eliminar para siempre'),
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(fontFamily: 'Jakarta', color: Soft.ink)),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    final uid = SupabaseService.currentUserId;
    final res = await SupabaseService.client.rpc('delete_my_account').timeout(const Duration(seconds: 15));
    if (res is! Map || res['success'] != true) throw Exception(res is Map ? res['error'] : 'failed');

    // Forget everything this phone kept for that account.
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().toList()) {
      if (uid != null && k.contains(uid)) await prefs.remove(k);
    }
    try {
      await ref.read(authServiceProvider).signOut();
    } catch (_) {}
    messenger.showSnackBar(SnackBar(
      content: Text(tr('Tu cuenta se eliminó.'), style: TextStyle(fontFamily: 'Jakarta')),
      behavior: SnackBarBehavior.floating,
    ));
    if (context.mounted) context.go('/auth/login');
  } catch (_) {
    messenger.showSnackBar(SnackBar(
      content: Text(tr('No se pudo eliminar la cuenta. Checa tu conexión y vuelve a intentar.'),
          style: TextStyle(fontFamily: 'Jakarta')),
      behavior: SnackBarBehavior.floating,
    ));
  }
}
