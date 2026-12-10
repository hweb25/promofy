import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';
import '../../providers/promotion_provider.dart';
import '../../widgets/soft_ui.dart';

enum _Sort { nearby, best, popular, ending }

class PromotionsScreen extends ConsumerStatefulWidget {
  const PromotionsScreen({super.key});

  @override
  ConsumerState<PromotionsScreen> createState() => _PromotionsScreenState();
}

class _PromotionsScreenState extends ConsumerState<PromotionsScreen> {
  final _search = TextEditingController();
  String _query = '';
  String _category = 'all';
  _Sort _sort = _Sort.nearby;

  static const _categories = [
    ('all', 'Todas', Icons.apps_rounded),
    ('restaurant', 'Comida', Icons.restaurant_rounded),
    ('cafe', 'Café', Icons.coffee_rounded),
    ('bakery', 'Panadería', Icons.bakery_dining_rounded),
    ('bar', 'Bar', Icons.local_bar_rounded),
    ('food_truck', 'Food truck', Icons.delivery_dining_rounded),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  double _value(Promotion p) {
    switch (p.discountType) {
      case 'percentage':
        return p.discountValue ?? 0;
      case 'bogo':
        return 50;
      case 'free_item':
        return 45;
      case 'fixed':
        return 25;
      default:
        return 10;
    }
  }

  List<Promotion> _apply(List<Promotion> all) {
    final q = _query.trim().toLowerCase();
    final list = all.where((p) {
      final cat = (p.businessCategory ?? '').toLowerCase().replaceAll(' ', '_');
      if (_category != 'all' && cat != _category) return false;
      if (q.isEmpty) return true;
      return p.title.toLowerCase().contains(q) ||
          (p.businessName ?? '').toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);
    }).toList();
    switch (_sort) {
      case _Sort.nearby:
        list.sort((a, b) => (a.distanceMeters ?? 1e9).compareTo(b.distanceMeters ?? 1e9));
      case _Sort.best:
        list.sort((a, b) => _value(b).compareTo(_value(a)));
      case _Sort.popular:
        list.sort((a, b) => b.currentRedemptions.compareTo(a.currentRedemptions));
      case _Sort.ending:
        list.sort((a, b) => a.endsAt.compareTo(b.endsAt));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(nearbyPromotionsProvider);

    return Container(
      color: Colors.white,
      child: RefreshIndicator(
        color: Soft.ink,
        onRefresh: () async => ref.invalidate(nearbyPromotionsProvider),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  child: Row(
                    children: [
                      SoftIconButton(
                        icon: Icons.map_outlined,
                        onTap: () => context.go('/consumer/map'),
                      ),
                      const Spacer(),
                      PopupMenuButton<_Sort>(
                        initialValue: _sort,
                        onSelected: (s) => setState(() => _sort = s),
                        color: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: _Sort.nearby, child: Text('Más cerca primero')),
                          PopupMenuItem(value: _Sort.best, child: Text('Mayor descuento')),
                          PopupMenuItem(value: _Sort.popular, child: Text('Más canjeadas')),
                          PopupMenuItem(value: _Sort.ending, child: Text('Terminan pronto')),
                        ],
                        child: const IgnorePointer(child: SoftIconButton(icon: Icons.tune_rounded)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(24, 26, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Encuentra tu', style: Soft.hello),
                    Text('próxima oferta', style: Soft.display),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(20)),
                  child: TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 14.5, color: Soft.ink),
                    decoration: InputDecoration(
                      hintText: 'Tacos, café, sushi…',
                      hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 14.5, color: Soft.muted),
                      prefixIcon: const Icon(Icons.search_rounded, color: Soft.ink, size: 22),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 20, color: Soft.muted),
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                            ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final (key, label, icon) = _categories[i];
                    final on = key == _category;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _category = key);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: on ? Soft.brand : Soft.grey,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Icon(icon, size: 17, color: on ? Colors.white : Soft.ink),
                            const SizedBox(width: 7),
                            Text(label,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: on ? Colors.white : Soft.ink,
                                )),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            ...async.when(
              loading: () => [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList.separated(
                    itemCount: 3,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (_, __) => Container(
                      height: 250,
                      decoration: BoxDecoration(color: Soft.greyTile, borderRadius: BorderRadius.circular(30)),
                    ).animate(onPlay: (c) => c.repeat(reverse: true)).fade(begin: 0.5, end: 1, duration: 800.ms),
                  ),
                ),
              ],
              error: (_, __) => [
                SliverToBoxAdapter(
                  child: _Empty(
                    icon: Icons.wifi_off_rounded,
                    title: 'No se pudieron cargar las ofertas',
                    body: 'Revisa tu conexión e inténtalo de nuevo.',
                    action: 'Reintentar',
                    onAction: () => ref.invalidate(nearbyPromotionsProvider),
                  ),
                ),
              ],
              data: (promos) {
                final list = _apply(promos);
                if (list.isEmpty) {
                  final filtered = promos.isNotEmpty;
                  return [
                    SliverToBoxAdapter(
                      child: _Empty(
                        icon: filtered ? Icons.search_off_rounded : Icons.near_me_rounded,
                        title: filtered ? 'Nada coincide' : 'Aún no hay ofertas cerca',
                        body: filtered
                            ? 'Prueba otra palabra o categoría.'
                            : 'Activa la ubicación o explora el mapa.',
                        action: filtered ? 'Quitar filtros' : 'Abrir mapa',
                        onAction: filtered
                            ? () {
                                _search.clear();
                                setState(() {
                                  _query = '';
                                  _category = 'all';
                                });
                              }
                            : () => context.go('/consumer/map'),
                      ),
                    ),
                  ];
                }
                return [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 14),
                      child: Text(
                        '${list.length} ${list.length == 1 ? 'oferta' : 'ofertas'} · ${_sortLabel()}',
                        style: Soft.label,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (_, i) => _DealCard(
                        promo: list[i],
                        onTap: () => context.push('/consumer/promotion/${list[i].id}'),
                      ).animate().fadeIn(delay: (40 * i).ms, duration: 350.ms).slideY(begin: 0.08, end: 0),
                    ),
                  ),
                ];
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  String _sortLabel() {
    switch (_sort) {
      case _Sort.nearby:
        return 'más cerca primero';
      case _Sort.best:
        return 'mayor descuento';
      case _Sort.popular:
        return 'más canjeadas';
      case _Sort.ending:
        return 'terminan pronto';
    }
  }
}

class _DealCard extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onTap;
  const _DealCard({required this.promo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final low = promo.isLowStock;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Soft.grey,
          borderRadius: BorderRadius.circular(30),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 176,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'promo-${promo.id}',
                    child: Photo(promo.imageUrl, radius: BorderRadius.circular(24)),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                      child: Text(promo.discountLabel,
                          style: const TextStyle(
                              fontFamily: 'Poppins', fontSize: 13, fontWeight: FontWeight.w800, color: Soft.ink)),
                    ),
                  ),
                  if (low)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(color: Soft.brand, borderRadius: BorderRadius.circular(14)),
                        child: Text('Quedan ${promo.remainingRedemptions}',
                            style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 14, 8, 8),
              child: Row(
                children: [
                  LogoAvatar(promo.businessLogo, size: 44, radius: 15),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(promo.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Soft.ink)),
                        Text(
                          [
                            promo.businessName ?? '',
                            if (promo.formattedDistance.isNotEmpty) promo.formattedDistance,
                          ].join('  ·  '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Soft.label,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: Soft.brand, borderRadius: BorderRadius.circular(15)),
                    child: const Icon(Icons.arrow_outward_rounded, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;
  const _Empty({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(color: Soft.blueTile, borderRadius: BorderRadius.circular(30)),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Icon(icon, color: AppTheme.primaryColor),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontSize: 18, fontWeight: FontWeight.w700, color: Soft.ink)),
            const SizedBox(height: 6),
            Text(body, textAlign: TextAlign.center, style: Soft.label.copyWith(fontSize: 13.5, height: 1.5)),
            const SizedBox(height: 18),
            WhitePillButton(label: action, icon: Icons.arrow_forward_rounded, onTap: onAction),
          ],
        ),
      ),
    );
  }
}
