import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../services/notification_service.dart';
import '../../services/supabase_service.dart';
import '../../widgets/soft_ui.dart';
import '../../widgets/account_actions.dart';
import '../../services/coupon_wallet.dart';

const _buildNumber = String.fromEnvironment('BUILD_NUMBER', defaultValue: 'dev');

/// Asks the server to send a real push to this phone (Firebase end to end).
Future<void> _testServerPush(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String t) => messenger.showSnackBar(SnackBar(
        content: Text(t, style: const TextStyle(fontFamily: 'Poppins')),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ));
  say('Pidiendo al servidor que te envíe una oferta…');
  try {
    await SupabaseService.client.functions.invoke('send-notification');
    say('¡Enviada! Llegará en unos segundos.');
  } catch (e) {
    final m = e.toString();
    if (m.contains('push_not_configured')) {
      say('Las notificaciones del servidor aún no están activas.');
    } else if (m.contains('no_push_token') || m.contains('push_token_expired')) {
      say('Este teléfono aún no está registrado. Vuelve a abrir la app e inténtalo de nuevo.');
    } else {
      say('No se pudo enviar. Inténtalo en un minuto.');
    }
  }
}

/// Fires a real deal alert (sound + rich preview) using the nearest deal.
Future<void> _testAlert(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(
    content: Text('Enviando una alerta de prueba…', style: TextStyle(fontFamily: 'Poppins')),
    behavior: SnackBarBehavior.floating,
    duration: Duration(seconds: 2),
  ));
  try {
    final promos = await ref.read(nearbyPromotionsProvider.future);
    if (promos.isNotEmpty) {
      final p = promos.first;
      await NotificationService().showPromotionNotification(
        title: '${p.discountLabel} en ${p.businessName ?? 'un lugar cerca'}',
        body: '${p.title}${p.formattedDistance.isEmpty ? '' : ' · a ${p.formattedDistance}'}. Toca para canjear.',
        promotionId: p.id,
        imageUrl: p.imageUrl,
        logoUrl: p.businessLogo,
        businessName: p.businessName,
        discountLabel: p.discountLabel,
      );
      return;
    }
  } catch (_) {}
  await NotificationService().showPromotionNotification(
    title: '2x1 en Taquería Masaryk',
    body: '2x1 en tacos al pastor · a 250 m. Toca para canjear.',
    imageUrl: 'https://images.unsplash.com/photo-1582234372722-50d7ccc30ebd?auto=format&fit=crop&q=80&w=1000',
    logoUrl: 'https://images.unsplash.com/photo-1660180750968-4fbc84789a96?auto=format&fit=crop&q=80&w=240&h=240',
    businessName: 'Taquería Masaryk',
    discountLabel: '2x1',
  );
}


class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final redemptions = ref.watch(myRedemptionsProvider);
    final isOwner = ref.watch(isBusinessOwnerProvider);

    final fullName = profile?['full_name']?.toString().trim() ?? '';
    final name = fullName.isEmpty ? 'Miembro' : fullName;
    final email = profile?['email']?.toString() ?? ref.watch(currentUserProvider)?.email ?? '';
    final list = redemptions.valueOrNull ?? const [];
    final claimed = list.length;
    final redeemed = list.where((r) => r.isRedeemed).length;
    final coupons = ref.watch(couponWalletProvider).where((c) => c.isActive).toList();
    String n(int v) => redemptions.isLoading ? '–' : '$v';

    return Container(
      color: Colors.white,
      child: RefreshIndicator(
        color: Soft.brand,
        onRefresh: () async => ref.invalidate(myRedemptionsProvider),
        child: ListView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 14, 24, 40),
          children: [
            Row(
              children: [
                SoftIconButton(icon: Icons.home_outlined, onTap: () => context.go('/consumer')),
                const Spacer(),
                Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(gradient: Soft.brandGradient, borderRadius: BorderRadius.circular(17)),
                  child: Text(name[0].toUpperCase(),
                      style: const TextStyle(
                          fontFamily: 'Poppins', fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ],
            ),
            const SizedBox(height: 30),
            const Text('Hola,', style: Soft.hello),
            GestureDetector(
              onTap: () => showEditNameSheet(context, ref, fullName),
              child: Text(name, style: Soft.display, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            if (email.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(email, style: Soft.label.copyWith(fontSize: 13.5)),
            ],
            const SizedBox(height: 28),
            const Text('Tus ahorros', style: Soft.section),
            const SizedBox(height: 14),
            SizedBox(
              height: 168,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StatTile(
                      vertical: true,
                      icon: Icons.local_offer_rounded,
                      value: n(claimed),
                      caption: 'canjeadas',
                      color: Soft.blueTile,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      vertical: true,
                      icon: Icons.verified_rounded,
                      value: n(redeemed),
                      caption: 'usadas',
                      color: Soft.skyTile,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      vertical: true,
                      icon: Icons.qr_code_rounded,
                      value: '${coupons.length}',
                      caption: 'activas',
                      color: Soft.greyTile,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0),
            if (coupons.isNotEmpty) ...[
              const SizedBox(height: 28),
              Row(
                children: [
                  const Text('Mis cupones', style: Soft.section),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => context.go('/consumer/coupons'),
                    child: const Text('Ver todos',
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...coupons.take(3).map((c) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: Soft.brand,
                    borderRadius: BorderRadius.circular(24),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => context.push('/consumer/redemption/${c.id}'),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(15)),
                              child: const Icon(Icons.qr_code_2_rounded, color: Colors.white),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${c.discountLabel} · ${c.businessName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white)),
                                  Text('${c.code} · ${expiryLabel(c)}',
                                      style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 12.5,
                                          color: Colors.white.withOpacity(0.65))),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 28),
            const Text('Ajustes', style: Soft.section),
            const SizedBox(height: 12),
            _Row(
              icon: Icons.person_outline_rounded,
              label: 'Tu nombre',
              caption: fullName.isEmpty ? 'Dinos cómo llamarte' : fullName,
              onTap: () => showEditNameSheet(context, ref, fullName),
            ),
            _Row(
              icon: Icons.tune_rounded,
              label: 'Mi ciudad e intereses',
              caption: 'Elige qué ofertas quieres ver',
              onTap: () => context.push('/setup?edit=1'),
            ),
            _Row(
              icon: Icons.notifications_active_outlined,
              label: 'Probar una alerta',
              caption: 'Escucha el sonido y mira la vista previa',
              onTap: () => _testAlert(context, ref),
            ),
            _Row(
              icon: Icons.cloud_upload_outlined,
              label: 'Probar notificación del servidor',
              caption: 'Una oferta real enviada a este teléfono',
              onTap: () => _testServerPush(context),
            ),
            _Row(
              icon: Icons.storefront_outlined,
              label: isOwner ? 'Modo negocio' : 'Registra tu negocio',
              caption: isOwner ? 'Gestiona tus ofertas y valida códigos' : 'Publica ofertas para la gente cerca',
              onTap: () => context.go(isOwner ? '/business' : '/auth/role-select'),
            ),
            _Row(
              icon: Icons.map_outlined,
              label: 'Explorar el mapa',
              caption: 'Mira todas las ofertas a tu alrededor',
              onTap: () => context.go('/consumer/map'),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 58,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(authServiceProvider).signOut();
                  if (context.mounted) context.go('/auth/login');
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Soft.ink,
                  side: const BorderSide(color: Color(0xFFE1E4EA), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                ),
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: const Text('Cerrar sesión',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: () => confirmDeleteAccount(context, ref),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFE5484D)),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Eliminar cuenta',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
            const LegalLinks(),
            Center(child: Text('Promofy · build $_buildNumber', style: Soft.label.copyWith(fontSize: 12))),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String caption;
  final VoidCallback onTap;
  const _Row({required this.icon, required this.label, required this.caption, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Soft.grey,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                  child: Icon(icon, color: Soft.ink, size: 21),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: const TextStyle(
                              fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w600, color: Soft.ink)),
                      Text(caption, style: Soft.label),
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
