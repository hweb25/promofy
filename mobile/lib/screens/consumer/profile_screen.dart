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

/// Test tools (alert preview, server push) stay hidden from customers.
/// Tapping the version line 7 times shows them, like Android's developer options.
final _devToolsProvider = StateProvider<bool>((ref) => false);
int _versionTaps = 0;

/// Asks the server to send a real push to this phone (Firebase end to end).
Future<void> _testServerPush(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String t) => messenger.showSnackBar(SnackBar(
        content: Text(t, style: const TextStyle(fontFamily: 'Jakarta')),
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
      say('Las notificaciones del servidor todavía no están activas.');
    } else if (m.contains('no_push_token') || m.contains('push_token_expired')) {
      say('Este teléfono todavía no está registrado. Cierra y abre la app, y vuelve a intentarlo.');
    } else {
      say('No se pudo enviar. Intenta en un minuto.');
    }
  }
}

/// Fires a real deal alert (sound + rich preview) using the nearest deal.
Future<void> _testAlert(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(
    content: Text('Enviando una alerta de prueba…', style: TextStyle(fontFamily: 'Jakarta')),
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

    return ColoredBox(
      color: Colors.white,
      child: RefreshIndicator(
        color: Soft.brand,
        onRefresh: () async => ref.invalidate(myRedemptionsProvider),
        child: ListView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 32),
          children: [
            const Text('Perfil', style: Soft.display),
            const SizedBox(height: 18),
            // ── Identity ─────────────────────────────────────────────────
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                  child: Text(name[0].toUpperCase(),
                      style: const TextStyle(
                          fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => showEditNameSheet(context, ref, fullName),
                        child: Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700, color: Soft.ink)),
                      ),
                      if (email.isNotEmpty)
                        Text(email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // ── Savings: one card, three numbers ─────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Soft.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _Stat(value: n(claimed), label: 'Canjeadas'),
                    const VerticalDivider(width: 1, color: Soft.line),
                    _Stat(value: n(redeemed), label: 'Usadas'),
                    const VerticalDivider(width: 1, color: Soft.line),
                    _Stat(value: '${coupons.length}', label: 'Activas', highlight: coupons.isNotEmpty),
                  ],
                ),
              ),
            ).animate().fadeIn(duration: 300.ms),
            if (coupons.isNotEmpty) ...[
              const SizedBox(height: 26),
              Row(
                children: [
                  const Expanded(child: Text('Cupones activos', style: Soft.section)),
                  TextButton(
                    onPressed: () => context.go('/consumer/coupons'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                      textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Ver todos'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _Group(
                children: coupons.take(3).map((c) {
                  return _Row(
                    icon: Icons.qr_code_2_rounded,
                    iconColor: AppTheme.primaryColor,
                    label: '${c.discountLabel} · ${c.businessName}',
                    caption: expiryLabel(c),
                    onTap: () => context.push('/consumer/redemption/${c.id}'),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 26),
            const Text('Ajustes', style: Soft.section),
            const SizedBox(height: 10),
            _Group(
              children: [
                _Row(
                  icon: Icons.receipt_long_outlined,
                  label: 'Mis pedidos y citas',
                  caption: 'Para recoger, a domicilio y citas agendadas',
                  onTap: () => context.push('/consumer/orders'),
                ),
                _Row(
                  icon: Icons.manage_accounts_outlined,
                  label: 'Tu cuenta',
                  caption: 'Nombre, teléfono, correo y contraseña',
                  onTap: () => context.push('/account'),
                ),
                _Row(
                  icon: Icons.tune_rounded,
                  label: 'Mi ciudad e intereses',
                  caption: 'Elige qué ofertas quieres ver',
                  onTap: () => context.push('/setup?edit=1'),
                ),
                _Row(
                  icon: Icons.map_outlined,
                  label: 'Explorar el mapa',
                  caption: 'Todas las ofertas a tu alrededor',
                  onTap: () => context.go('/consumer/map'),
                ),
                _Row(
                  icon: Icons.storefront_outlined,
                  label: isOwner ? 'Modo negocio' : 'Registra tu negocio',
                  caption: isOwner ? 'Gestiona tus ofertas y valida códigos' : 'Publica ofertas para la gente de tu colonia',
                  onTap: () => context.go(isOwner ? '/business' : '/auth/role-select'),
                ),
              ],
            ),
            if (ref.watch(_devToolsProvider)) ...[
            const SizedBox(height: 22),
            const Text('Herramientas de prueba', style: Soft.section),
            const SizedBox(height: 10),
            _Group(
              children: [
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
              ],
            ),
            ],
            const SizedBox(height: 22),
            _Group(
              children: [
                _Row(
                  icon: Icons.logout_rounded,
                  iconColor: AppTheme.errorColor,
                  label: 'Cerrar sesión',
                  labelColor: AppTheme.errorColor,
                  chevron: false,
                  onTap: () async {
                    await ref.read(authServiceProvider).signOut();
                    if (context.mounted) context.go('/auth/login');
                  },
                ),
                _Row(
                  icon: Icons.delete_outline_rounded,
                  iconColor: AppTheme.errorColor,
                  label: 'Eliminar cuenta',
                  labelColor: AppTheme.errorColor,
                  chevron: false,
                  onTap: () => confirmDeleteAccount(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const LegalLinks(),
            Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (++_versionTaps >= 7 && !ref.read(_devToolsProvider)) {
                    ref.read(_devToolsProvider.notifier).state = true;
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Herramientas de prueba activadas'),
                      behavior: SnackBarBehavior.floating,
                    ));
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('Promofy · versión $_buildNumber',
                      style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: Soft.muted)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final bool highlight;
  const _Stat({required this.value, required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: highlight ? AppTheme.primaryColor : Soft.ink)),
          Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

/// Bordered group of rows separated by hairlines (iOS settings style).
class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Soft.line),
        borderRadius: BorderRadius.circular(14),
      ),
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
  final Color? iconColor;
  final Color? labelColor;
  final bool chevron;
  const _Row({
    required this.icon,
    required this.label,
    this.caption,
    required this.onTap,
    this.iconColor,
    this.labelColor,
    this.chevron = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        child: Row(
          children: [
            Icon(icon, color: iconColor ?? Soft.ink, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: labelColor ?? Soft.ink)),
                  if (caption != null)
                    Text(caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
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
