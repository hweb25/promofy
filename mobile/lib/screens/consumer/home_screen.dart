import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';
import '../../providers/auth_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../widgets/soft_ui.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _ctaHidden = false;

  static const _weekdays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
  static const _dayNames = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

  void _open(Promotion p) => context.push('/consumer/promotion/${p.id}');

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final nearby = ref.watch(nearbyPromotionsProvider);
    final fullName = profile?['full_name']?.toString().trim() ?? '';
    final name = fullName.isEmpty ? 'there' : fullName.split(' ').first;
    final avatar = profile?['avatar_url']?.toString();

    return Container(
      color: Colors.white,
      child: RefreshIndicator(
        color: Soft.brand,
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
                        icon: Icons.grid_view_rounded,
                        onTap: () => context.go('/consumer/promotions'),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => context.go('/consumer/profile'),
                        child: _Avatar(url: avatar, name: name),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hola,', style: Soft.hello),
                    Text(name, style: Soft.display, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
              ),
            ),
            ...nearby.when(
              data: (promos) => _content(promos),
              loading: () => [const SliverToBoxAdapter(child: _Loading())],
              error: (_, __) => [
                SliverToBoxAdapter(
                  child: _Message(
                    icon: Icons.wifi_off_rounded,
                    title: 'No se pudieron cargar las ofertas',
                    body: 'Revisa tu conexión y desliza hacia abajo para actualizar.',
                    action: 'Reintentar',
                    onAction: () => ref.invalidate(nearbyPromotionsProvider),
                  ),
                ),
              ],
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(List<Promotion> promos) {
    if (promos.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _Message(
            icon: Icons.near_me_rounded,
            title: 'Aún no hay ofertas cerca',
            body: 'Activa tu ubicación, cambia tus intereses o abre el mapa para explorar otras zonas.',
            action: 'Abrir mapa',
            onAction: () => context.go('/consumer/map'),
          ),
        ),
      ];
    }

    final byDistance = [...promos]
      ..sort((a, b) => (a.distanceMeters ?? 1e9).compareTo(b.distanceMeters ?? 1e9));
    final closest = byDistance.first;
    final best = [...promos]..sort((a, b) => _score(b).compareTo(_score(a)));
    final top = best.first;
    final percentDeals = promos.where((p) => p.discountType == 'percentage').toList();
    final maxPercent = percentDeals.isEmpty
        ? null
        : percentDeals.map((p) => p.discountValue ?? 0).reduce((a, b) => a > b ? a : b).round();

    final perDay = List.generate(7, (i) {
      return promos.where((p) => p.activeDays.isEmpty || p.activeDays.contains(_weekdays[i])).length;
    });
    var busiest = 0;
    for (var i = 1; i < 7; i++) {
      if (perDay[i] > perDay[busiest]) busiest = i;
    }
    final today = DateTime.now().weekday - 1;
    if (perDay[today] == perDay[busiest]) busiest = today;

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 14),
          child: Text('Cerca de ti', style: Soft.section),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SizedBox(
            height: 196,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatTile(
                    vertical: true,
                    icon: Icons.local_offer_rounded,
                    value: '${promos.length}',
                    caption: promos.length == 1 ? 'oferta activa' : 'ofertas activas',
                    color: Soft.blueTile,
                    onTap: () => context.go('/consumer/promotions'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: StatTile(
                          icon: Icons.percent_rounded,
                          value: maxPercent != null ? '$maxPercent%' : top.discountLabel,
                          caption: 'mejor descuento',
                          color: Soft.mintTile,
                          onTap: () => _open(top),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: StatTile(
                          icon: Icons.near_me_rounded,
                          value: closest.formattedDistance.isEmpty ? '—' : closest.formattedDistance,
                          caption: 'oferta más cerca',
                          color: Soft.greyTile,
                          onTap: () => _open(closest),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ).animate().fadeIn(delay: 80.ms, duration: 400.ms).slideY(begin: 0.08, end: 0),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 16, 16, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFFEDEFF2)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Más ofertas', style: Soft.label),
                      Text(_dayNames[busiest],
                          style: const TextStyle(
                              fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w600, color: Soft.ink)),
                    ],
                  ),
                ),
                DayBars(values: perDay, highlight: busiest),
              ],
            ),
          ),
        ).animate().fadeIn(delay: 140.ms, duration: 400.ms),
      ),
      if (!_ctaHidden)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
            child: DarkCta(
              title: '¡${top.discountLabel} en ${top.businessName ?? 'un lugar'} cerca de ti!',
              secondary: 'Omitir',
              primary: '¡Vamos!',
              onSecondary: () => setState(() => _ctaHidden = true),
              onPrimary: () => _open(top),
            ),
          ).animate().fadeIn(delay: 200.ms, duration: 400.ms).slideY(begin: 0.1, end: 0),
        ),
      SliverToBoxAdapter(
        child: _Header(
          title: 'Cerca de ti',
          action: 'Mapa',
          onAction: () => context.go('/consumer/map'),
        ),
      ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 300,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: byDistance.length.clamp(0, 8),
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => _FeatureCard(promo: byDistance[i], onTap: () => _open(byDistance[i]))
                .animate()
                .fadeIn(delay: (60 * i).ms, duration: 350.ms)
                .slideX(begin: 0.1, end: 0),
          ),
        ),
      ),
      SliverToBoxAdapter(child: _Header(title: 'Todas las ofertas')),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        sliver: SliverList.separated(
          itemCount: best.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _DealRow(promo: best[i], onTap: () => _open(best[i])),
        ),
      ),
    ];
  }

  double _score(Promotion p) {
    switch (p.discountType) {
      case 'percentage':
        return (p.discountValue ?? 0);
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
}

class _Avatar extends StatelessWidget {
  final String? url;
  final String name;
  const _Avatar({required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    final hasPhoto = url != null && url!.isNotEmpty;
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        gradient: Soft.brandGradient,
        borderRadius: BorderRadius.circular(17),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasPhoto
          ? Photo(url, width: 50, height: 50)
          : Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'P',
              style: const TextStyle(
                  fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const _Header({required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 30, 16, 14),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Soft.section)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: Soft.ink),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(action!,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Tall photo card ("program" card in the reference).
class _FeatureCard extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onTap;
  const _FeatureCard({required this.promo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: Soft.float),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(tag: 'promo-${promo.id}', child: Photo(promo.imageUrl)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x00000000), Color(0xCC0A0A0C)],
                  stops: [0, 0.42, 1],
                ),
              ),
            ),
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: Text(promo.discountLabel,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 12.5, fontWeight: FontWeight.w700, color: Soft.ink)),
              ),
            ),
            if (promo.formattedDistance.isNotEmpty)
              Positioned(
                top: 14,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.35), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      const Icon(Icons.near_me_rounded, size: 12, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(promo.formattedDistance,
                          style: const TextStyle(
                              fontFamily: 'Jakarta', fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(promo.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 19,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: Colors.white)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      LogoAvatar(promo.businessLogo, size: 30, radius: 10),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(promo.businessName ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: 'Jakarta',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withOpacity(0.9))),
                      ),
                    ],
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

/// Compact list row ("Warm Up" card in the reference).
class _DealRow extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onTap;
  const _DealRow({required this.promo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Soft.grey,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Photo(promo.imageUrl, width: 76, height: 76, radius: BorderRadius.circular(18)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [promo.businessName ?? '', if (promo.formattedDistance.isNotEmpty) promo.formattedDistance]
                          .join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Soft.label,
                    ),
                    const SizedBox(height: 3),
                    Text(promo.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'Jakarta',
                            fontSize: 15,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: Soft.ink)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: Soft.brand, borderRadius: BorderRadius.circular(14)),
                child: Text(promo.discountLabel,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    Widget box(double h, {double? w}) => Container(
          height: h,
          width: w,
          decoration: BoxDecoration(color: Soft.greyTile, borderRadius: BorderRadius.circular(26)),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          box(18, w: 110),
          const SizedBox(height: 14),
          SizedBox(
            height: 196,
            child: Row(children: [
              Expanded(child: box(196)),
              const SizedBox(width: 12),
              Expanded(child: Column(children: [Expanded(child: box(0)), const SizedBox(height: 12), Expanded(child: box(0))])),
            ]),
          ),
          const SizedBox(height: 12),
          box(80),
          const SizedBox(height: 22),
          box(150),
        ],
      ).animate(onPlay: (c) => c.repeat(reverse: true)).fade(begin: 0.55, end: 1, duration: 800.ms),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;
  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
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
                    fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700, color: Soft.ink)),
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
