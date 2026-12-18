import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/es.dart';
import '../../config/theme.dart';
import '../../models/business_page.dart';
import '../../models/promotion.dart';
import '../../providers/business_page_provider.dart';
import '../../widgets/deal_tiles.dart';
import '../../widgets/loyalty_ui.dart';
import '../../widgets/ordering_ui.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

const _mapTone = ColorFilter.matrix(<double>[
  0.3405, 0.5264, 0.0531, 0, 20,
  0.1565, 0.7104, 0.0531, 0, 20,
  0.1565, 0.5264, 0.2371, 0, 24,
  0, 0, 0, 1, 0,
]);

const _food = {'restaurant', 'bar', 'cafe', 'food_truck', 'bakery', 'pastry', 'ice_cream'};
const _services = {'spa', 'massage', 'beauty', 'chiropractor', 'dentist', 'gym', 'hotel', 'attraction'};

/// A business's page for customers: who they are, where, when they're open,
/// the deals they have now and their menu (or services / products).
class BusinessPageScreen extends ConsumerStatefulWidget {
  final String businessId;

  /// The deal the customer came from, if any (for the distance).
  final Promotion? from;
  const BusinessPageScreen({super.key, required this.businessId, this.from});

  @override
  ConsumerState<BusinessPageScreen> createState() => _BusinessPageScreenState();
}

class _BusinessPageScreenState extends ConsumerState<BusinessPageScreen> {
  static const _coverH = 230.0;
  static const _tabsH = 58.0;

  final _scroll = ScrollController();
  final _keys = [GlobalKey(), GlobalKey(), GlobalKey()];
  int _tab = 0;
  bool _collapsed = false;
  bool _menuOpen = false;
  Position? _me;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    if (widget.from?.distanceMeters == null) _locate();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    if (kIsWeb) return;
    try {
      final p = await Geolocator.getLastKnownPosition();
      if (mounted && p != null) setState(() => _me = p);
    } catch (_) {}
  }

  double get _pinnedBottom => MediaQuery.paddingOf(context).top + kToolbarHeight + _tabsH;

  void _onScroll() {
    final collapsed = _scroll.offset > _coverH - kToolbarHeight - 30;
    // A section is "current" once its top passes a line a third of the way
    // down the visible area under the bars.
    final screenH = MediaQuery.sizeOf(context).height;
    final line = _pinnedBottom + (screenH - _pinnedBottom) * 0.33;
    var tab = 0;
    for (var i = 0; i < _keys.length; i++) {
      final box = _keys[i].currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy <= line) tab = i;
    }
    // At the very end the last section may be too short to reach the top.
    if (_scroll.hasClients && _scroll.position.extentAfter < 8) tab = _keys.length - 1;
    if (collapsed != _collapsed || tab != _tab) {
      setState(() {
        _collapsed = collapsed;
        _tab = tab;
      });
    }
  }

  void _jumpTo(int i) {
    HapticFeedback.selectionClick();
    final box = _keys[i].currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final target = (_scroll.offset + box.localToGlobal(Offset.zero).dy - _pinnedBottom - 4)
        .clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.animateTo(target, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  String _distance(BusinessPage b) {
    final d = widget.from?.distanceMeters;
    if (d != null) return Es.distance(d);
    if (_me != null && b.lat != null && b.lng != null) {
      return Es.distance(Geolocator.distanceBetween(_me!.latitude, _me!.longitude, b.lat!, b.lng!));
    }
    return '';
  }

  // ── Actions ─────────────────────────────────────────────────────────────

  Future<void> _open(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _snack(tr('No se pudo abrir'));
    } catch (_) {
      _snack(tr('No se pudo abrir'));
    }
  }

  void _directions(BusinessPage b) {
    HapticFeedback.selectionClick();
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    if (b.lat != null && b.lng != null) {
      _open(ios
          ? Uri.https('maps.apple.com', '/', {'daddr': '${b.lat},${b.lng}', 'q': b.name})
          : Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '${b.lat},${b.lng}'}));
    } else {
      final q = [b.name, b.fullAddress].where((s) => s.isNotEmpty).join(', ');
      _open(ios
          ? Uri.https('maps.apple.com', '/', {'q': q})
          : Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': q}));
    }
  }

  void _call(String phone) {
    final n = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (n.isEmpty) return;
    _open(Uri(scheme: 'tel', path: n));
  }

  void _web(String site) {
    final s = site.contains('://') ? site : 'https://$site';
    final u = Uri.tryParse(s);
    if (u == null || !(u.scheme == 'https' || u.scheme == 'http') || u.host.isEmpty) return;
    _open(u);
  }

  void _share(BusinessPage b) {
    final n = b.deals.length;
    final deals = n == 0 ? '' : n == 1 ? tr(' Tiene 1 oferta en Promofy.') : tr(' Tiene {0} ofertas en Promofy.', [n]);
    Share.share('${b.name} — ${b.fullAddress}.$deals');
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500)),
      backgroundColor: Soft.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ));
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(businessPageProvider(widget.businessId));
    return Scaffold(
      backgroundColor: Colors.white,
      body: async.when(
        loading: () => _Loading(from: widget.from),
        error: (e, _) => _Failed(
          gone: e is BusinessGone,
          onRetry: () => ref.invalidate(businessPageProvider(widget.businessId)),
        ),
        data: _page,
      ),
    );
  }

  Widget _page(BusinessPage b) {
    final cover = b.coverUrl ?? b.deals.map((d) => d.imageUrl).whereType<String>().firstOrNull;
    final menuTitle = _food.contains(b.category)
        ? tr('Menú')
        : _services.contains(b.category)
            ? tr('Servicios')
            : tr('Productos');
    final distance = _distance(b);
    final now = DateTime.now();
    final open = b.openAt(now);
    final status = b.statusLabel(now);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (_collapsed ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
          .copyWith(statusBarColor: Colors.transparent),
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: _coverH,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            automaticallyImplyLeading: false,
            titleSpacing: 0,
            title: AnimatedOpacity(
              opacity: _collapsed ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: Text(b.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: Soft.ink)),
            ),
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: _RoundButton(
                icon: Icons.arrow_back_rounded,
                tip: tr('Atrás'),
                flat: _collapsed,
                onTap: () => context.canPop() ? context.pop() : context.go('/consumer'),
              ),
            ),
            leadingWidth: 64,
            actions: [
              _RoundButton(icon: Icons.adaptive.share, tip: tr('Compartir'), flat: _collapsed, onTap: () => _share(b)),
              const SizedBox(width: 12),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  cover != null
                      ? Photo(cover, fallbackIcon: AppTheme.categoryIcon(b.category))
                      : _CoverFallback(category: b.category),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x73000000), Color(0x00000000), Color(0x00000000), Color(0x40000000)],
                        stops: [0, 0.38, 0.7, 1],
                      ),
                    ),
                  ),
                  if (b.deals.isNotEmpty)
                    Positioned(
                      right: 16,
                      bottom: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Soft.accent, borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          b.deals.length == 1 ? tr('1 oferta activa') : tr('{0} ofertas activas', [b.deals.length]),
                          style: const TextStyle(
                              fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Who, where, open now, quick actions ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      LogoAvatar(b.logoUrl, size: 64, radius: 18),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(b.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontFamily: 'Jakarta',
                                          fontSize: 22,
                                          height: 1.2,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.5,
                                          color: Soft.ink)),
                                ),
                                if (b.verified) ...[
                                  const SizedBox(width: 6),
                                  Tooltip(
                                    message: tr('Negocio verificado'),
                                    child: Icon(Icons.verified_rounded, size: 19, color: Soft.accent),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              [Es.category(b.category), if (distance.isNotEmpty) 'a $distance', if (b.city.isNotEmpty) b.city]
                                  .where((s) => s.isNotEmpty)
                                  .join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (open != null) ...[
                    const SizedBox(height: 14),
                    _OpenBadge(open: open, detail: status),
                  ],
                  if (b.description != null) ...[
                    const SizedBox(height: 14),
                    Text(b.description!,
                        style: const TextStyle(
                            fontFamily: 'Jakarta', fontSize: 14.5, height: 1.5, color: Color(0xFF4A4F5C))),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _Action(
                          icon: Icons.directions_rounded,
                          label: tr('Cómo llegar'),
                          primary: true,
                          onTap: () => _directions(b),
                        ),
                      ),
                      if (b.phone != null) ...[
                        const SizedBox(width: 8),
                        Expanded(child: _Action(icon: Icons.call_rounded, label: tr('Llamar'), onTap: () => _call(b.phone!))),
                      ],
                      if (b.website != null) ...[
                        const SizedBox(width: 8),
                        Expanded(child: _Action(icon: Icons.language_rounded, label: tr('Sitio web'), onTap: () => _web(b.website!))),
                      ],
                      const SizedBox(width: 8),
                      Expanded(child: _Action(icon: Icons.adaptive.share, label: tr('Compartir'), onTap: () => _share(b))),
                    ],
                  ),
                  if (b.canOrder || b.canBook) ...[
                    const SizedBox(height: 12),
                    OrderButtons(
                      onPickup: b.canPickup ? () => context.push('/consumer/order/${b.id}?mode=pickup') : null,
                      onDelivery: b.canDeliver ? () => context.push('/consumer/order/${b.id}?mode=delivery') : null,
                      onBook: b.canBook ? () => context.push('/consumer/book/${b.id}') : null,
                      caption: tr('Le pagas directo al negocio · sin comisiones'),
                    ),
                  ],
                  LoyaltyBanner(businessId: widget.businessId),
                ],
              ),
            ),
          ),

          // ── Section tabs (stay under the bar while scrolling) ──
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabsHeader(
              height: _tabsH,
              labels: [
                b.deals.isEmpty ? tr('Ofertas') : tr('Ofertas · {0}', [b.deals.length]),
                menuTitle,
                tr('Información'),
              ],
              selected: _tab,
              onTap: _jumpTo,
            ),
          ),

          // ── Deals ──
          SliverToBoxAdapter(
            child: Padding(
              key: _keys[0],
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Ofertas de hoy'), style: Soft.section),
                  const SizedBox(height: 12),
                  if (b.deals.isEmpty)
                    _Note(
                      icon: Icons.local_offer_outlined,
                      text: tr('Por ahora no tiene ofertas. Échale un ojo más tarde.'),
                    )
                  else
                    for (final d in b.deals)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _OfferTile(
                          promo: d,
                          current: d.id == widget.from?.id,
                          onTap: () => context.push('/consumer/promotion/${d.id}'),
                        ),
                      ),
                ],
              ),
            ),
          ),

          // ── Menu ──
          SliverToBoxAdapter(
            child: Padding(
              key: _keys[1],
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: _MenuSection(
                title: menuTitle,
                page: b,
                open: _menuOpen,
                onToggle: () => setState(() => _menuOpen = !_menuOpen),
              ),
            ),
          ),

          // ── Info ──
          SliverToBoxAdapter(
            child: Padding(
              key: _keys[2],
              padding: EdgeInsets.fromLTRB(20, 22, 20, 32 + MediaQuery.paddingOf(context).bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Información'), style: Soft.section),
                  const SizedBox(height: 12),
                  if (b.lat != null && b.lng != null) ...[
                    _MiniMap(lat: b.lat!, lng: b.lng!, category: b.category, onTap: () => _directions(b)),
                    const SizedBox(height: 12),
                  ],
                  _InfoCard(children: [
                    _InfoLine(
                      icon: Icons.place_outlined,
                      title: b.address.isNotEmpty ? b.address : b.city,
                      subtitle: b.address.isNotEmpty ? b.city : null,
                      action: tr('Cómo llegar'),
                      onTap: () => _directions(b),
                    ),
                    if (b.phone != null)
                      _InfoLine(icon: Icons.call_outlined, title: b.phone!, action: tr('Llamar'), onTap: () => _call(b.phone!)),
                    if (b.website != null)
                      _InfoLine(
                        icon: Icons.language_rounded,
                        title: b.website!.replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'/$'), ''),
                        action: tr('Abrir'),
                        onTap: () => _web(b.website!),
                      ),
                  ]),
                  if (b.hasHours) ...[
                    const SizedBox(height: 12),
                    _HoursCard(page: b, now: now),
                  ],
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.go('/consumer/map'),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: Text(tr('Ver ofertas cercanas en el mapa')),
                      style: TextButton.styleFrom(
                        foregroundColor: Soft.accentDeep,
                        textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pieces ────────────────────────────────────────────────────────────────

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final String tip;
  final bool flat;
  final VoidCallback onTap;
  const _RoundButton({required this.icon, required this.tip, required this.flat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: flat ? Soft.grey : Colors.white,
        shape: const CircleBorder(),
        elevation: flat ? 0 : 2,
        shadowColor: const Color(0x33000000),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Tooltip(
            message: tip,
            child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 21, color: Soft.ink)),
          ),
        ),
      ),
    );
  }
}

class _CoverFallback extends StatelessWidget {
  final String category;
  const _CoverFallback({required this.category});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B78FF), Color(0xFF2F6BFF), Color(0xFF1A45B5)],
        ),
      ),
      child: Center(child: Icon(AppTheme.categoryIcon(category), size: 64, color: Colors.white.withOpacity(0.55))),
    );
  }
}

class _OpenBadge extends StatelessWidget {
  final bool open;
  final String? detail;
  const _OpenBadge({required this.open, this.detail});

  @override
  Widget build(BuildContext context) {
    final c = open ? AppTheme.successColor : const Color(0xFFD64545);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: c.withOpacity(0.08), borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(open ? tr('Abierto') : tr('Cerrado'),
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: c)),
          if (detail != null)
            Text(' · $detail',
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Color(0xFF4A4F5C))),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool primary;
  final VoidCallback onTap;
  const _Action({required this.icon, required this.label, required this.onTap, this.primary = false});

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : Soft.ink;
    return Material(
      color: primary ? Soft.accent : Soft.grey,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          height: 66,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: fg),
              const SizedBox(height: 5),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  final double height;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onTap;
  _TabsHeader({required this.height, required this.labels, required this.selected, required this.onTap});

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: overlapsContent || shrinkOffset > 0 ? Soft.line : Colors.white)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final on = i == selected;
          return GestureDetector(
            onTap: () => onTap(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? Soft.ink : Soft.grey,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(labels[i],
                  style: TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: on ? Colors.white : Soft.ink)),
            ),
          );
        },
      ),
    );
  }

  @override
  bool shouldRebuild(_TabsHeader old) =>
      old.selected != selected || old.labels.join() != labels.join() || old.height != height;
}

class _OfferTile extends StatelessWidget {
  final Promotion promo;
  final bool current;
  final VoidCallback onTap;
  const _OfferTile({required this.promo, required this.current, required this.onTap});

  String get _when {
    final s = promo.activeTimeStart, e = promo.activeTimeEnd;
    String f(String t) => t.length >= 5 ? t.substring(0, 5) : t;
    final hours = (s == null || e == null) ? tr('Todo el día') : '${f(s)}–${f(e)}';
    return tr('{0} · hasta el {1}', [hours, DateFormat('d MMM', dateLocale).format(promo.endsAt)]);
  }

  @override
  Widget build(BuildContext context) {
    final p = promo;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: current ? Soft.accent.withOpacity(0.45) : Soft.line),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                height: 84,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Photo(p.imageUrl,
                        radius: BorderRadius.circular(13),
                        fallbackIcon: AppTheme.categoryIcon(p.businessCategory ?? 'other')),
                    Positioned(left: 6, bottom: 6, child: _SmallTag(p.discountLabel)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (current)
                      Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: Text(tr('La que estabas viendo'),
                            style: TextStyle(
                                fontFamily: 'Jakarta', fontSize: 11.5, fontWeight: FontWeight.w700, color: Soft.accent)),
                      ),
                    Text(p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'Jakarta', fontSize: 15, height: 1.3, fontWeight: FontWeight.w600, color: Soft.ink)),
                    const SizedBox(height: 4),
                    Text(_when,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                    if (p.isLowStock) ...[
                      const SizedBox(height: 3),
                      Text(tr('¡Quedan {0}!', [p.remainingRedemptions]),
                          style: const TextStyle(
                              fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.errorColor)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: Soft.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallTag extends StatelessWidget {
  final String label;
  const _SmallTag(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 72),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(color: Soft.accent, borderRadius: BorderRadius.circular(7)),
      child: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}

class _MenuSection extends StatelessWidget {
  final String title;
  final BusinessPage page;
  final bool open;
  final VoidCallback onToggle;
  const _MenuSection({required this.title, required this.page, required this.open, required this.onToggle});

  static const _preview = 8;

  @override
  Widget build(BuildContext context) {
    final sections = page.menuSections;
    final total = page.menu.length;

    final children = <Widget>[];
    var shown = 0;
    for (final (name, items) in sections) {
      if (!open && shown >= _preview) break;
      if (name.isNotEmpty) {
        children.add(Padding(
          padding: EdgeInsets.only(top: children.isEmpty ? 0 : 18, bottom: 4),
          child: Text(name.toUpperCase(),
              style: const TextStyle(
                  fontFamily: 'Jakarta', fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Soft.muted)),
        ));
      }
      for (final m in items) {
        if (!open && shown >= _preview) break;
        children.add(_MenuRow(item: m, price: page.price(m.price)));
        shown++;
      }
    }

    final what = title == tr('Menú')
        ? tr('su menú')
        : title == tr('Servicios')
            ? tr('sus servicios y precios')
            : tr('sus productos');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: Soft.section)),
            if (total > 0)
              Text(total == 1 ? tr('1 producto') : tr('{0} productos', [total]),
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
          ],
        ),
        const SizedBox(height: 10),
        if (total == 0)
          _Note(icon: Icons.restaurant_menu_rounded, text: tr('Este negocio todavía no sube {0}.', [what]))
        else
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Soft.line),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        if (total > _preview) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: onToggle,
              style: TextButton.styleFrom(
                foregroundColor: Soft.ink,
                backgroundColor: Soft.grey,
                minimumSize: const Size(0, 46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600),
              ),
              child: Text(open ? tr('Ver menos') : tr('Ver {0} completo ({1})', [title.toLowerCase(), total])),
            ),
          ),
        ],
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final MenuItem item;
  final String price;
  const _MenuRow({required this.item, required this.price});

  @override
  Widget build(BuildContext context) {
    final priceText = Text(price,
        style: TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: price == tr('Gratis') ? AppTheme.successColor : Soft.ink));
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.name,
            style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14.5, height: 1.3, fontWeight: FontWeight.w600, color: Soft.ink)),
        if (item.description != null) ...[
          const SizedBox(height: 2),
          Text(item.description!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, height: 1.4, color: AppTheme.textSecondary)),
        ],
        if (item.durationMinutes != null) ...[
          const SizedBox(height: 3),
          Row(children: [
            const Icon(Icons.schedule_rounded, size: 13, color: AppTheme.textSecondary),
            const SizedBox(width: 4),
            Text('${item.durationMinutes} min',
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
          ]),
        ],
        if (item.imageUrl != null && price.isNotEmpty) ...[const SizedBox(height: 4), priceText],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: text),
          const SizedBox(width: 12),
          if (item.imageUrl != null)
            Photo(item.imageUrl, width: 68, height: 68, radius: BorderRadius.circular(12))
          else if (price.isNotEmpty)
            priceText,
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Note({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Soft.skyTile, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, size: 22, color: Soft.accentDeep),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, height: 1.45, color: Color(0xFF4A4F5C))),
          ),
        ],
      ),
    );
  }
}

class _MiniMap extends StatelessWidget {
  final double lat;
  final double lng;
  final String category;
  final VoidCallback onTap;
  const _MiniMap({required this.lat, required this.lng, required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final at = LatLng(lat, lng);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 150,
        child: Stack(
          children: [
            IgnorePointer(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: at,
                  initialZoom: 15.5,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.promofy.app',
                    maxZoom: 19,
                    tileBuilder: (context, tile, _) => ColorFiltered(colorFilter: _mapTone, child: tile),
                  ),
                  MarkerLayer(markers: [
                    Marker(
                      point: at,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Soft.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [BoxShadow(color: Soft.accent.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: Icon(AppTheme.categoryIcon(category), size: 20, color: Colors.white),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
            Positioned.fill(child: Material(color: Colors.transparent, child: InkWell(onTap: onTap))),
            Positioned(
              right: 6,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                color: Colors.white.withOpacity(0.75),
                child: Text(tr('© OpenStreetMap'),
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 9.5, color: Color(0xFF4A4F5C))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(const Divider(height: 1, indent: 52, color: Soft.line));
      rows.add(children[i]);
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Soft.line),
      ),
      child: Column(children: rows),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String action;
  final VoidCallback onTap;
  const _InfoLine({required this.icon, required this.title, this.subtitle, required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: Soft.ink),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14.5, fontWeight: FontWeight.w600, color: Soft.ink)),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(subtitle!,
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(action,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: Soft.accentDeep)),
          ],
        ),
      ),
    );
  }
}

class _HoursCard extends StatelessWidget {
  final BusinessPage page;
  final DateTime now;
  const _HoursCard({required this.page, required this.now});

  @override
  Widget build(BuildContext context) {
    final today = BusinessPage.weekdays[now.weekday - 1];
    final labels = {for (final d in BusinessPage.weekdays) d: page.hoursLabel(d)};
    final same = labels.values.toSet().length == 1;

    Widget row(String day, String hours, bool bold) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(
                child: Text(day,
                    style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 14,
                        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                        color: Soft.ink)),
              ),
              Text(hours,
                  style: TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 14,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                      color: hours == tr('Cerrado') ? AppTheme.textSecondary : Soft.ink)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Soft.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 22, color: Soft.ink),
              SizedBox(width: 14),
              Text(tr('Horario'),
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 14.5, fontWeight: FontWeight.w600, color: Soft.ink)),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Column(
              children: same
                  ? [row(tr('Todos los días'), labels[today]!, true)]
                  : [
                      for (final d in BusinessPage.weekdays)
                        row(BusinessPage.dayName(d) + (d == today ? tr(' (hoy)') : ''), labels[d]!, d == today),
                    ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  final Promotion? from;
  const _Loading({this.from});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(height: 230, radius: 0),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              from?.businessLogo != null
                  ? LogoAvatar(from!.businessLogo, size: 64, radius: 18)
                  : const SkeletonBox(height: 64, width: 64, radius: 18),
              const SizedBox(width: 14),
              Expanded(
                child: from?.businessName != null
                    ? Text(from!.businessName!,
                        style: const TextStyle(
                            fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w700, color: Soft.ink))
                    : const SkeletonBox(height: 22),
              ),
            ],
          ),
        ),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: SkeletonBox(height: 66, radius: 16)),
        const SizedBox(height: 20),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: SkeletonBox(height: 104, radius: 18)),
        const SizedBox(height: 10),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: SkeletonBox(height: 104, radius: 18)),
      ],
    );
  }
}

class _Failed extends StatelessWidget {
  final bool gone;
  final VoidCallback onRetry;
  const _Failed({required this.gone, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 0, 0),
            child: _RoundButton(
              icon: Icons.arrow_back_rounded,
              tip: tr('Atrás'),
              flat: true,
              onTap: () => context.canPop() ? context.pop() : context.go('/consumer'),
            ),
          ),
          const SizedBox(height: 40),
          EmptyState(
            icon: gone ? Icons.storefront_outlined : Icons.wifi_off_rounded,
            title: gone ? tr('Este negocio ya no está en Promofy') : tr('No pudimos cargar el negocio'),
            body: gone ? tr('Puede que haya cerrado su cuenta.') : tr('Checa tu conexión y vuelve a intentar.'),
            action: gone ? null : tr('Reintentar'),
            onAction: gone ? null : onRetry,
          ),
        ],
      ),
    );
  }
}
