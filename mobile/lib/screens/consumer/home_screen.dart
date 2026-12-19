import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/es.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';
import '../../providers/auth_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../providers/prefs_provider.dart';
import '../../widgets/deal_tiles.dart';
import '../../widgets/soft_ui.dart';
import '../../services/gamification.dart';
import 'package:promofy/config/i18n.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  void _open(Promotion p) => context.push('/consumer/promotion/${p.id}');

  static final _shortcuts = [
    for (final k in const ['restaurant', 'cafe', 'pastry', 'supermarket', 'spa', 'beauty', 'womens_fashion', 'bar', 'attraction'])
      (k, Es.categoryShort(k), Es.categoryIcons[k]!),
  ];

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final nearby = ref.watch(nearbyPromotionsProvider);
    final city = ref.watch(userPrefsProvider).cityInfo?.name;
    final fullName = profile?['full_name']?.toString().trim() ?? '';
    final name = fullName.isEmpty ? '' : fullName.split(' ').first;
    final avatar = profile?['avatar_url']?.toString();

    return ColoredBox(
      color: Colors.white,
      child: RefreshIndicator(
        color: Soft.brand,
        onRefresh: () async => ref.invalidate(nearbyAllPromotionsProvider),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            // ── Location + avatar ──────────────────────────────────────
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => context.go('/consumer/map'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name.isEmpty ? tr('Ofertas cerca de') : tr('¡Qué onda, {0}! · ofertas cerca de', [name]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded, size: 18, color: AppTheme.primaryColor),
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(city ?? tr('Tu ubicación'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontFamily: 'Jakarta',
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: Soft.ink)),
                                    ),
                                    const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: Soft.ink),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const _PointsPill(),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => context.go('/consumer/profile'),
                        child: _Avatar(url: avatar, name: name),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // ── Search (opens the offers tab) ──────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Material(
                  color: Soft.grey,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => context.go('/consumer/promotions?search=1'),
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          SizedBox(width: 14),
                          Icon(Icons.search_rounded, size: 22, color: AppTheme.textSecondary),
                          SizedBox(width: 10),
                          Text(tr('Busca tacos, café, bares…'),
                              style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // ── Category shortcuts ─────────────────────────────────────
            SliverToBoxAdapter(
              child: SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  itemCount: _shortcuts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final (key, label, icon) = _shortcuts[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.go('/consumer/promotions?cat=$key'),
                      child: SizedBox(
                        width: 66,
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(color: Soft.blueTile, shape: BoxShape.circle),
                              child: Icon(icon, size: 22, color: AppTheme.primaryColor),
                            ),
                            const SizedBox(height: 6),
                            Text(label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontFamily: 'Jakarta',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: Soft.ink)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            ...nearby.when(
              data: (promos) => _content(promos),
              loading: () => [const SliverToBoxAdapter(child: _Loading())],
              error: (_, __) => [
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: tr('No se pudieron cargar las ofertas'),
                    body: tr('Checa tu conexión y jala hacia abajo para actualizar.'),
                    action: tr('Reintentar'),
                    onAction: () => ref.invalidate(nearbyAllPromotionsProvider),
                  ),
                ),
              ],
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(List<Promotion> promos) {
    if (promos.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.near_me_rounded,
            title: tr('Todavía no hay ofertas por aquí'),
            body: tr('Prende tu ubicación, cambia lo que se te antoja o abre el mapa para explorar otras zonas.'),
            action: tr('Abrir mapa'),
            onAction: () => context.go('/consumer/map'),
          ),
        ),
      ];
    }

    final byDistance = [...promos]
      ..sort((a, b) => (a.distanceMeters ?? 1e9).compareTo(b.distanceMeters ?? 1e9));
    final best = [...promos]..sort((a, b) => _score(b).compareTo(_score(a)));
    final top = best.first;
    final w = MediaQuery.sizeOf(context).width;

    return [
      // ── Featured: the best deal around ──────────────────────────────
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: _Featured(promo: top, onTap: () => _open(top)),
        ).animate().fadeIn(duration: 300.ms),
      ),
      // ── Nearby carousel ─────────────────────────────────────────────
      SliverToBoxAdapter(
        child: SectionHeader(
          title: tr('Cerquita de ti'),
          action: tr('Ver mapa'),
          onAction: () => context.go('/consumer/map'),
        ),
      ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 214,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: byDistance.length.clamp(0, 8),
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => DealCard(
              promo: byDistance[i],
              width: (w * 0.68).clamp(220.0, 300.0),
              imageHeight: 150,
              hero: false,
              onTap: () => _open(byDistance[i]),
            ),
          ),
        ),
      ),
      // ── Everything, best value first ────────────────────────────────
      SliverToBoxAdapter(
        child: SectionHeader(
          title: tr('Los descuentos más chidos'),
          action: tr('Ver todo'),
          onAction: () => context.go('/consumer/promotions'),
        ),
      ),
      SliverList.builder(
        itemCount: best.length,
        itemBuilder: (_, i) => DealRow(promo: best[i], onTap: () => _open(best[i])),
      ),
    ];
  }

  double _score(Promotion p) {
    switch (p.discountType) {
      case 'percentage':
        return (p.discountValue ?? 0);
      case 'bogo':
        return 50;
      case 'three_for_two':
        return 33;
      case 'free_item':
        return 45;
      case 'birthday':
        return 40;
      case 'fixed':
        return 25;
      default:
        return 10;
    }
  }
}

/// Wide banner for the top deal: photo, dark fade, discount, title, business.
class _Featured extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onTap;
  const _Featured({required this.promo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = promo;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Material(
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(16),
        color: Soft.brandDeep,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                Hero(tag: 'promo-${p.id}', child: Photo(p.imageUrl))
              else
                const DecoratedBox(decoration: BoxDecoration(gradient: Soft.brandGradient)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0x14000000), Color(0xB3000000)],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                top: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                  child: Text(tr('DESTACADA'),
                      style: TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 10.5,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w700,
                          color: Soft.ink)),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DiscountTag(p.discountLabel),
                          const SizedBox(height: 8),
                          Text(p.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 20,
                                  height: 1.2,
                                  letterSpacing: -0.3,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          const SizedBox(height: 2),
                          Text(dealMeta(p),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 12.5,
                                  color: Colors.white.withValues(alpha: 0.85))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_forward_rounded, size: 20, color: Soft.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String? url;
  final String name;
  const _Avatar({required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    final hasPhoto = url != null && url!.isNotEmpty;
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AppTheme.primaryColor,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasPhoto
          ? Photo(url, width: 40, height: 40)
          : Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'P',
              style: const TextStyle(
                  fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
            ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AspectRatio(aspectRatio: 16 / 9, child: SkeletonBox(height: double.infinity, radius: 16)),
          const SizedBox(height: 28),
          const SkeletonBox(height: 18, width: 120, radius: 6),
          const SizedBox(height: 14),
          Row(children: const [
            Expanded(child: SkeletonBox(height: 150, radius: 14)),
            SizedBox(width: 14),
            Expanded(child: SkeletonBox(height: 150, radius: 14)),
          ]),
        ],
      ).animate(onPlay: (c) => c.repeat(reverse: true)).fade(begin: 0.55, end: 1, duration: 800.ms),
    );
  }
}

/// The customer's points; opens the profile with level and badges.
class _PointsPill extends ConsumerWidget {
  const _PointsPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gamificationProvider).valueOrNull;
    if (g == null) return const SizedBox.shrink();
    return GestureDetector(
      onTap: () => context.go('/consumer/profile'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: Soft.skyTile, borderRadius: BorderRadius.circular(99)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(g.streakWeeks > 1 ? Icons.local_fire_department_rounded : Icons.bolt_rounded,
                size: 16, color: g.streakWeeks > 1 ? const Color(0xFFFF8A3D) : Soft.accent),
            const SizedBox(width: 3),
            Text('${g.points}',
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: Soft.accent)),
          ],
        ),
      ),
    );
  }
}
