import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/es.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';
import '../../providers/promotion_provider.dart';
import '../../widgets/deal_tiles.dart';
import '../../widgets/soft_ui.dart';
import '../../widgets/complete_plan.dart';
import 'package:promofy/config/i18n.dart';

enum _Sort { nearby, best, popular, ending }

class PromotionsScreen extends ConsumerStatefulWidget {
  /// Category to start on (from home's shortcuts), e.g. 'bar'.
  final String? initialCategory;

  /// Focus the search box on open (from home's search bar).
  final bool focusSearch;
  const PromotionsScreen({super.key, this.initialCategory, this.focusSearch = false});

  @override
  ConsumerState<PromotionsScreen> createState() => _PromotionsScreenState();
}

class _PromotionsScreenState extends ConsumerState<PromotionsScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  String _category = 'all';
  _Sort _sort = _Sort.nearby;

  @override
  void initState() {
    super.initState();
    _applyRoute();
  }

  @override
  void didUpdateWidget(PromotionsScreen old) {
    super.didUpdateWidget(old);
    if (old.initialCategory != widget.initialCategory || old.focusSearch != widget.focusSearch) {
      _applyRoute();
    }
  }

  void _applyRoute() {
    final cat = widget.initialCategory;
    if (cat != null && _categories.any((c) => c.$1 == cat)) _category = cat;
    if (widget.focusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  static List<(String, String, IconData)> get _categories => [
    ('all', tr('Todas'), Icons.apps_rounded),
    for (final k in Es.categories.keys) (k, Es.categoryShort(k), Es.categoryIcons[k]!),
  ];

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  double _value(Promotion p) {
    switch (p.discountType) {
      case 'percentage':
        return p.discountValue ?? 0;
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

    return ColoredBox(
      color: Colors.white,
      child: RefreshIndicator(
        color: Soft.brand,
        onRefresh: () async => ref.invalidate(nearbyAllPromotionsProvider),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                  child: Row(
                    children: [
                      Expanded(child: Text(tr('Ofertas'), style: Soft.display)),
                      IconButton(
                        tooltip: tr('Ver en el mapa'),
                        icon: const Icon(Icons.map_outlined, color: Soft.ink),
                        onPressed: () => context.go('/consumer/map'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: SizedBox(
                  height: 48,
                  child: TextField(
                    controller: _search,
                    focusNode: _searchFocus,
                    onChanged: (v) => setState(() => _query = v),
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink),
                    decoration: InputDecoration(
                      hintText: tr('Busca tacos, café, bares…'),
                      hintStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary),
                      prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textSecondary, size: 22),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.cancel_rounded, size: 18, color: Soft.muted),
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                            ),
                      filled: true,
                      fillColor: Soft.grey,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      enabledBorder:
                          OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 56,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final (key, label, icon) = _categories[i];
                    final on = key == _category;
                    return Material(
                      color: on ? Soft.ink : Colors.white,
                      shape: StadiumBorder(side: BorderSide(color: on ? Soft.ink : const Color(0xFFDDE0E5))),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _category = key);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              Icon(icon, size: 16, color: on ? Colors.white : Soft.ink),
                              const SizedBox(width: 6),
                              Text(label,
                                  style: TextStyle(
                                    fontFamily: 'Jakarta',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: on ? Colors.white : Soft.ink,
                                  )),
                            ],
                          ),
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
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  sliver: SliverList.separated(
                    itemCount: 3,
                    separatorBuilder: (_, __) => const SizedBox(height: 24),
                    itemBuilder: (_, __) => const SkeletonBox(height: 230, radius: 14).animate(onPlay: (c) => c.repeat(reverse: true)).fade(begin: 0.5, end: 1, duration: 800.ms),
                  ),
                ),
              ],
              error: (_, __) => [
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: tr('No se pudieron cargar las ofertas'),
                    body: tr('Checa tu conexión y vuelve a intentar.'),
                    action: tr('Reintentar'),
                    onAction: () => ref.invalidate(nearbyAllPromotionsProvider),
                  ),
                ),
              ],
              data: (promos) {
                final list = _apply(promos);
                if (list.isEmpty) {
                  final filtered = promos.isNotEmpty;
                  return [
                    SliverToBoxAdapter(
                      child: EmptyState(
                        icon: filtered ? Icons.search_off_rounded : Icons.near_me_rounded,
                        title: filtered ? tr('No encontramos nada así') : tr('Todavía no hay ofertas por aquí'),
                        body: filtered
                            ? tr('Prueba con otra palabra o categoría.')
                            : tr('Prende la ubicación o explora el mapa.'),
                        action: filtered ? tr('Quitar filtros') : tr('Abrir mapa'),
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
                final split = list.length < 3 ? list.length : 3;
                return [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${list.length} ${list.length == 1 ? 'oferta' : 'ofertas'}',
                              style: const TextStyle(
                                  fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary),
                            ),
                          ),
                          PopupMenuButton<_Sort>(
                            initialValue: _sort,
                            onSelected: (s) => setState(() => _sort = s),
                            color: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            itemBuilder: (_) => [
                              PopupMenuItem(value: _Sort.nearby, child: Text(tr('Más cerca'))),
                              PopupMenuItem(value: _Sort.best, child: Text(tr('Mayor descuento'))),
                              PopupMenuItem(value: _Sort.popular, child: Text(tr('Más canjeadas'))),
                              PopupMenuItem(value: _Sort.ending, child: Text(tr('Se acaban pronto'))),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.swap_vert_rounded, size: 18, color: Soft.ink),
                                  const SizedBox(width: 4),
                                  Text(_sortLabel(),
                                      style: const TextStyle(
                                          fontFamily: 'Jakarta',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Soft.ink)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Deals, with "Completa tu plan" after the first three.
                  _deals(list, 0, split),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: split < list.length ? 22 : 26),
                      child: CompletePlanCarousel(
                        deals: list,
                        onOpen: (d) => context.push('/consumer/promotion/${d.id}'),
                      ),
                    ),
                  ),
                  _deals(list, split, list.length),
                ];
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  /// Deal cards [from] to [to] (not included) of [list].
  Widget _deals(List<Promotion> list, int from, int to) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverList.separated(
          itemCount: to - from,
          separatorBuilder: (_, __) => const SizedBox(height: 22),
          itemBuilder: (_, j) {
            final i = from + j;
            return DealCard(
              promo: list[i],
              imageHeight: 180,
              onTap: () => context.push('/consumer/promotion/${list[i].id}'),
            ).animate().fadeIn(delay: (30 * i.clamp(0, 6)).ms, duration: 300.ms);
          },
        ),
      );

  String _sortLabel() {
    switch (_sort) {
      case _Sort.nearby:
        return tr('Más cerca');
      case _Sort.best:
        return tr('Mayor descuento');
      case _Sort.popular:
        return tr('Más canjeadas');
      case _Sort.ending:
        return tr('Se acaban pronto');
    }
  }
}
