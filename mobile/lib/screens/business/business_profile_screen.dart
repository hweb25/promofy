import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/es.dart';
import '../../config/theme.dart';
import '../../models/business.dart';
import '../../providers/auth_provider.dart';
import '../../providers/business_provider.dart';
import '../../widgets/account_actions.dart';
import '../../widgets/business_ui.dart';
import '../../widgets/effects.dart';
import 'loyalty_settings_screen.dart';
import 'package:promofy/config/i18n.dart';


final _planNames = {
  'free': (tr('Local'), tr('2 km')),
  'premium': (tr('Zona'), tr('5 km')),
  'gold': (tr('Ciudad'), tr('toda tu ciudad')),
  'state': (tr('Estado'), tr('todo tu estado')),
};

/// "Perfil" tab: the active store, its details, the owner's other stores and
/// the account menu.
class BusinessProfileScreen extends ConsumerStatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  ConsumerState<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends ConsumerState<BusinessProfileScreen> {
  bool _uploading = false;

  Future<void> _changeLogo(Business biz) async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      final Uint8List bytes = await file.readAsBytes();
      final ext = file.name.contains('.') ? file.name.split('.').last.toLowerCase() : 'jpg';
      await ref.read(businessServiceProvider).uploadLogo(biz.id, bytes, ext, file.mimeType ?? 'image/jpeg');
      refreshBusinesses(ref);
      if (mounted) showPromofySnack(context, tr('Logo actualizado'));
    } catch (_) {
      if (mounted) showPromofySnack(context, tr('No se pudo subir el logo'), error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _menu(String v) async {
    if (v == 'switch') {
      await ref.read(authServiceProvider).updateProfile({'role': 'consumer'});
      if (mounted) context.go('/consumer');
    } else if (v == 'logout') {
      await ref.read(authServiceProvider).signOut();
      if (mounted) context.go('/auth/login');
    } else if (v == 'lang') {
      await showLanguagePicker(context);
    } else if (v == 'account') {
      context.push('/account');
    } else if (v == 'support') {
      context.push('/support');
    } else if (v == 'privacy') {
      await openLegal(context, 'privacidad');
    } else if (v == 'terms') {
      await openLegal(context, 'terminos');
    } else if (v == 'delete') {
      await confirmDeleteAccount(context, ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(myBusinessProvider);
    final stores = ref.watch(myBusinessesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Mi negocio')),
        actions: [
          PopupMenuButton<String>(
            onSelected: _menu,
            itemBuilder: (_) => [
              PopupMenuItem(value: 'account', child: Text(tr('Mi cuenta'))),
              PopupMenuItem(value: 'lang', child: Text('${tr('Idioma')} · ${appLang.name}')),
              PopupMenuItem(value: 'support', child: Text(tr('Ayuda y soporte'))),
              PopupMenuItem(value: 'switch', child: Text(tr('Cambiar a cliente'))),
              PopupMenuItem(value: 'logout', child: Text(tr('Cerrar sesión'))),
              PopupMenuItem(value: 'privacy', child: Text(tr('Privacidad'))),
              PopupMenuItem(value: 'terms', child: Text(tr('Términos'))),
              PopupMenuItem(
                  value: 'delete', child: Text(tr('Eliminar cuenta'), style: TextStyle(color: Color(0xFFE5484D)))),
            ],
          ),
        ],
      ),
      body: active.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _Retry(onRetry: () => refreshBusinesses(ref)),
        data: (biz) {
          if (biz == null) return const _NoStore();
          final list = stores.valueOrNull ?? [biz];
          return RefreshIndicator(
            onRefresh: () async {
              refreshBusinesses(ref);
              await ref.read(myBusinessProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _Header(biz: biz, uploading: _uploading, onLogo: () => _changeLogo(biz)),
                const SizedBox(height: 16),
                _Details(biz: biz),
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/business/profile/edit', extra: biz),
                    icon: const Icon(Icons.edit_rounded, size: 20),
                    label: Text(tr('Editar perfil')),
                  ),
                ),
                const SizedBox(height: 32),
                _SectionTitle(
                  tr('Tus locales'),
                  trailing: '${list.length} ${list.length == 1 ? 'local' : 'locales'}',
                ),
                const SizedBox(height: 12),
                _Stores(stores: list, activeId: biz.id),
                const SizedBox(height: 32),
                _SectionTitle(tr('Clientes frecuentes')),
                const SizedBox(height: 12),
                LoyaltyEntryCard(businessId: biz.id),
                const SizedBox(height: 32),
                _SectionTitle(tr('Plan')),
                const SizedBox(height: 12),
                _PlanCard(biz: biz),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.biz, required this.uploading, required this.onLogo});

  final Business biz;
  final bool uploading;
  final VoidCallback onLogo;

  @override
  Widget build(BuildContext context) {
    final plan = _planNames[biz.subscriptionTier] ?? _planNames['free']!;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: uploading ? null : onLogo,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _Logo(biz: biz, size: 76),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: uploading
                        ? const Padding(
                            padding: EdgeInsets.all(6),
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  biz.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  '${Es.category(biz.category)} · ${biz.city}',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tr('Plan {0} · {1}', [plan.$1, plan.$2]),
                    style: const TextStyle(
                        color: AppTheme.accentDeep, fontSize: 12, fontWeight: FontWeight.w600, fontFamily: 'Jakarta'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.biz, required this.size});

  final Business biz;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = biz.name.trim().isEmpty ? '?' : biz.name.trim().characters.first.toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppTheme.accentSoft, borderRadius: BorderRadius.circular(size * 0.3)),
      child: Text(letter,
          style: TextStyle(
              fontFamily: 'Jakarta', fontSize: size * 0.4, fontWeight: FontWeight.w700, color: AppTheme.accentDeep)),
    );
    if (biz.logoUrl == null || biz.logoUrl!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.3),
      child: Image.network(biz.logoUrl!,
          width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.biz});

  final Business biz;

  @override
  Widget build(BuildContext context) {
    final rows = <(IconData, String, String)>[
      (Icons.location_on_rounded, tr('Dirección'), [biz.addressLine1, biz.city].where((s) => s.isNotEmpty).join(', ')),
      (Icons.phone_rounded, tr('Teléfono'), (biz.phone ?? '').isEmpty ? tr('Sin teléfono') : biz.phone!),
      (
        Icons.notes_rounded,
        tr('Descripción'),
        (biz.description ?? '').isEmpty ? tr('Añade una descripción para tus clientes') : biz.description!
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppTheme.dividerColor),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(rows[i].$1, size: 20, color: AppTheme.accentColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rows[i].$2, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        const SizedBox(height: 2),
                        Text(rows[i].$3,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w500, color: AppTheme.textPrimary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stores extends ConsumerWidget {
  const _Stores({required this.stores, required this.activeId});

  final List<Business> stores;
  final String activeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        children: [
          for (final s in stores) ...[
            InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: s.id == activeId
                  ? null
                  : () async {
                      HapticFeedback.selectionClick();
                      await setActiveBusiness(ref, s.id);
                      if (context.mounted) showPromofySnack(context, tr('Ahora trabajas con {0}', [s.name]));
                    },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    _Logo(biz: s, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 15, color: AppTheme.textPrimary)),
                          Text([s.addressLine1, s.city].where((x) => x.isNotEmpty).join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                        ],
                      ),
                    ),
                    if (s.id == activeId)
                      const Icon(Icons.check_circle_rounded, color: AppTheme.accentColor)
                    else
                      Text(tr('Usar'),
                          style: TextStyle(color: AppTheme.accentColor, fontWeight: FontWeight.w600, fontSize: 14)),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, indent: 72, color: AppTheme.dividerColor),
          ],
          InkWell(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
            onTap: () => context.push('/business/profile/new'),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: DecoratedBox(
                      decoration:
                          BoxDecoration(color: AppTheme.inputFill, borderRadius: BorderRadius.all(Radius.circular(13))),
                      child: Icon(Icons.add_rounded, color: AppTheme.textPrimary),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Añadir otro local'),
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppTheme.textPrimary)),
                        Text(tr('Otra sucursal con su dirección y sus promociones'),
                            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: AppTheme.textLight),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.biz});

  final Business biz;

  @override
  Widget build(BuildContext context) {
    final plan = _planNames[biz.subscriptionTier] ?? _planNames['free']!;
    return PressableScale(
      onTap: () => context.push('/business/subscription'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppTheme.softShadow,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Plan {0}', [plan.$1]),
                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                  Text(tr('Tus avisos llegan a {0}.', [plan.$2]),
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textLight),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text,
            style: const TextStyle(
                fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const Spacer(),
        if (trailing != null) Text(trailing!, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
      ],
    );
  }
}

class _NoStore extends StatelessWidget {
  const _NoStore();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront_rounded, size: 56, color: AppTheme.accentColor),
            const SizedBox(height: 16),
            Text(tr('Todavía no tienes un negocio'),
                style: TextStyle(
                    fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 8),
            Text(tr('Créalo en un minuto para publicar tus promociones.'),
                textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.push('/business/profile/new'),
              child: Text(tr('Crear mi negocio')),
            ),
          ],
        ),
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('No se pudo cargar tu negocio.'), style: TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(tr('Reintentar')),
          ),
        ],
      ),
    );
  }
}
