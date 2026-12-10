import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/es.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';
import '../../providers/auth_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../services/coupon_wallet.dart';
import '../../services/supabase_service.dart';
import '../../widgets/soft_ui.dart';

/// Deal screen: swipe left/right between the nearby businesses, tap the
/// photo to open it full screen, scroll up for the full deal details.
class PromotionDetailScreen extends ConsumerStatefulWidget {
  final String promotionId;
  const PromotionDetailScreen({super.key, required this.promotionId});

  @override
  ConsumerState<PromotionDetailScreen> createState() => _PromotionDetailScreenState();
}

class _PromotionDetailScreenState extends ConsumerState<PromotionDetailScreen> {
  bool _isClaiming = false;
  final _scroll = ScrollController();
  final _detailsKey = GlobalKey();
  PageController? _pages;
  String? _currentId;

  @override
  void initState() {
    super.initState();
    _currentId = widget.promotionId;
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pages?.dispose();
    super.dispose();
  }

  Future<void> _claim(String id) async {
    HapticFeedback.mediumImpact();
    if (SupabaseService.auth.currentSession == null) {
      _askToSignIn();
      return;
    }
    // Already holding a coupon for this deal? Open it (works offline too).
    final wallet = ref.read(couponWalletProvider.notifier);
    await wallet.ready.timeout(const Duration(seconds: 2), onTimeout: () {});
    if (!mounted) return;
    final existing = wallet.activeFor(id);
    if (existing != null) {
      context.push('/consumer/redemption/${existing.id}');
      return;
    }
    setState(() => _isClaiming = true);
    try {
      await ref.read(authServiceProvider).ensureProfile();
      final result =
          await ref.read(promotionServiceProvider).claimPromotion(id).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      if (result['success'] == true) {
        HapticFeedback.heavyImpact();
        context.push('/consumer/redemption/${result['redemption_id']}');
        return;
      }
      final err = result['error']?.toString() ?? '';
      if (err.toLowerCase().contains('already')) {
        // Older server: it refuses a second claim, so find the coupon we have.
        await wallet.sync();
        final again = wallet.activeFor(id);
        if (again != null && mounted) {
          context.push('/consumer/redemption/${again.id}');
          return;
        }
      }
      if (err.startsWith('Inicia sesión')) {
        _askToSignIn();
      } else {
        _snack(claimErrorEs(err));
      }
    } catch (e) {
      if (!mounted) return;
      final m = e.toString();
      if (m.contains('consumer_id') || m.contains('JWT')) {
        _askToSignIn();
      } else {
        _snack('No pudimos canjear la oferta. Revisa tu conexión e inténtalo de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
  }

  void _askToSignIn() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(Icons.confirmation_number_rounded, size: 36, color: AppTheme.primaryColor),
              ),
              const SizedBox(height: 16),
              const Text('Inicia sesión para canjear',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 20, fontWeight: FontWeight.w800, color: Soft.ink)),
              const SizedBox(height: 8),
              const Text(
                'Tus cupones se guardan en tu cuenta y en este teléfono, para mostrarlos en el negocio cuando quieras.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Poppins', fontSize: 14, height: 1.5, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.of(sheet).pop();
                    await SupabaseService.auth.signOut().catchError((_) {});
                    if (mounted) context.go('/auth/login');
                  },
                  child: const Text('Iniciar sesión'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500)),
      backgroundColor: Soft.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ));
  }

  void _showDetails() {
    final ctx = _detailsKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    }
  }

  void _openPhoto(Promotion p) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => _PhotoViewer(promo: p),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  /// The list the user swipes through: nearby deals (already filtered by
  /// their interests), with the opened deal first if it isn't in that list.
  List<Promotion> _deals(Promotion opened, List<Promotion> nearby) {
    if (nearby.any((n) => n.id == opened.id)) return nearby;
    return [opened, ...nearby];
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(promotionDetailProvider(widget.promotionId));
    final nearby = ref.watch(nearbyPromotionsProvider).valueOrNull ?? const <Promotion>[];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Soft.brandDeep,
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: Soft.brandBackdrop),
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4)),
            error: (_, __) => _ErrorState(
              onRetry: () => ref.invalidate(promotionDetailProvider(widget.promotionId)),
              onBack: () => context.pop(),
            ),
            data: (opened) {
              final deals = _deals(opened, nearby);
              var index = deals.indexWhere((d) => d.id == _currentId);
              if (index < 0) index = 0;
              _pages ??= PageController(initialPage: index, viewportFraction: 0.86);
              final current = deals[index];
              // Full record (hours, limits…) for the deal on screen; the
              // swipe list only carries the summary.
              final full = ref.watch(promotionDetailProvider(current.id)).valueOrNull;
              final shown = full ?? current;
              final distance = current.distanceMeters != null
                  ? Es.distance(current.distanceMeters)
                  : Es.distance(shown.distanceMeters);
              return _body(deals, index, shown, distance);
            },
          ),
        ),
      ),
    );
  }

  Widget _body(List<Promotion> deals, int index, Promotion shown, String distance) {
    final size = MediaQuery.of(context).size;
    final cardH = (size.height * 0.6).clamp(420.0, 640.0);

    return SingleChildScrollView(
      controller: _scroll,
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(
                children: [
                  SoftIconButton(
                    icon: Icons.chevron_left_rounded,
                    background: Colors.white.withOpacity(0.16),
                    color: Colors.white,
                    onTap: () => context.canPop() ? context.pop() : context.go('/consumer'),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        const Text('Ofertas',
                            style: TextStyle(
                                fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                        if (deals.length > 1)
                          Text('${index + 1} de ${deals.length}',
                              style: TextStyle(
                                  fontFamily: 'Poppins', fontSize: 12, color: Colors.white.withOpacity(0.7))),
                      ],
                    ),
                  ),
                  SoftIconButton(
                    icon: Icons.ios_share_rounded,
                    background: Colors.white.withOpacity(0.16),
                    color: Colors.white,
                    onTap: () => Share.share(
                        '${shown.discountLabel} en ${shown.businessName ?? 'Promofy'}: ${shown.title} — encontrado en Promofy'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: cardH,
            child: PageView.builder(
              controller: _pages,
              itemCount: deals.length,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _currentId = deals[i].id);
              },
              itemBuilder: (_, i) => AnimatedBuilder(
                animation: _pages!,
                builder: (_, child) {
                  var page = i.toDouble();
                  if (_pages!.hasClients && _pages!.position.haveDimensions) page = _pages!.page ?? page;
                  final t = (1 - (page - i).abs() * 0.08).clamp(0.9, 1.0);
                  return Transform.scale(scale: t, child: child);
                },
                child: _DealCard(
                  promo: deals[i],
                  claiming: _isClaiming && i == index,
                  onPhoto: () => _openPhoto(deals[i]),
                  onClaim: deals[i].isCurrentlyActive ? () => _claim(deals[i].id) : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (deals.length > 1) _Dots(count: deals.length, index: index),
          if (deals.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Desliza para ver más negocios',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: Colors.white.withOpacity(0.7))),
            ),
          GestureDetector(
            onTap: _showDetails,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 12, 0, 14),
              child: Column(
                children: [
                  const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white, size: 22)
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .moveY(begin: 0, end: -4, duration: 900.ms),
                  const Text('Ver detalles',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white)),
                ],
              ),
            ),
          ),
          _DetailsSheet(
            key: _detailsKey,
            promo: shown,
            distance: distance,
            claiming: _isClaiming,
            onClaim: () => _claim(shown.id),
            onMap: () => context.go('/consumer/map'),
            onPhoto: () => _openPhoto(shown),
          ),
        ],
      ),
    );
  }
}

/// Big photo card for one deal: discount, business and a Claim button on top
/// of the photo. Tapping the photo opens it full screen.
class _DealCard extends StatelessWidget {
  final Promotion promo;
  final bool claiming;
  final VoidCallback onPhoto;
  final VoidCallback? onClaim;
  const _DealCard({required this.promo, required this.claiming, required this.onPhoto, required this.onClaim});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(36);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(color: const Color(0xFF1A45B5).withOpacity(0.25), blurRadius: 36, offset: const Offset(0, 18)),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                onTap: onPhoto,
                child: Hero(tag: 'promo-${promo.id}', child: Photo(promo.imageUrl)),
              ),
              // Fade so the white text stays readable on any photo.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.35, 0.55, 1],
                      colors: [
                        Colors.black.withOpacity(0.25),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withOpacity(0.82),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Text(promo.discountLabel,
                      style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: Soft.ink)),
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: GestureDetector(
                  onTap: onPhoto,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), shape: BoxShape.circle),
                    child: const Icon(Icons.zoom_out_map_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        LogoAvatar(promo.businessLogo, size: 44, radius: 14),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(promo.businessName ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                              Text(
                                [
                                  Es.category(promo.businessCategory),
                                  if (promo.distanceMeters != null) 'a ${Es.distance(promo.distanceMeters)}',
                                ].where((s) => s.isNotEmpty).join('  ·  '),
                                style: TextStyle(
                                    fontFamily: 'Poppins', fontSize: 12, color: Colors.white.withOpacity(0.8)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(promo.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 22,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: Colors.white)),
                    const SizedBox(height: 14),
                    WhitePillButton(
                      label: onClaim != null ? 'Canjear' : 'No disponible',
                      loading: claiming,
                      onTap: onClaim,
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

class _Dots extends StatelessWidget {
  final int count;
  final int index;
  const _Dots({required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == index ? Colors.white : Colors.white.withOpacity(0.35),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}

/// Full-screen photo with pinch-to-zoom. Tap the X or swipe down to close.
class _PhotoViewer extends StatefulWidget {
  final Promotion promo;
  const _PhotoViewer({required this.promo});

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  double _drag = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.promo;
    final fade = (1 - _drag.abs() / 400).clamp(0.3, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black.withOpacity(fade),
        body: Stack(
          children: [
            GestureDetector(
              onVerticalDragUpdate: (d) => setState(() => _drag += d.delta.dy),
              onVerticalDragEnd: (d) {
                if (_drag.abs() > 120 || d.velocity.pixelsPerSecond.dy.abs() > 900) {
                  Navigator.of(context).pop();
                } else {
                  setState(() => _drag = 0);
                }
              },
              child: Center(
                child: Transform.translate(
                  offset: Offset(0, _drag),
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Hero(
                      tag: 'promo-${p.id}',
                      child: AspectRatio(
                        aspectRatio: 3 / 4,
                        child: Photo(p.imageUrl),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
                  alignment: Alignment.topRight,
                  child: SoftIconButton(
                    icon: Icons.close_rounded,
                    background: Colors.white.withOpacity(0.18),
                    color: Colors.white,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 24 + MediaQuery.of(context).padding.bottom,
              child: Opacity(
                opacity: fade,
                child: Row(
                  children: [
                    LogoAvatar(p.businessLogo, size: 48, radius: 15),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.businessName ?? '',
                              style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          Text('${p.discountLabel} · ${p.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontFamily: 'Poppins', fontSize: 13, color: Colors.white.withOpacity(0.75))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailsSheet extends StatelessWidget {
  final Promotion promo;
  final String distance;
  final bool claiming;
  final VoidCallback onClaim;
  final VoidCallback onMap;
  final VoidCallback onPhoto;
  const _DetailsSheet({
    super.key,
    required this.promo,
    required this.distance,
    required this.claiming,
    required this.onClaim,
    required this.onMap,
    required this.onPhoto,
  });

  String _hours() {
    final s = promo.activeTimeStart, e = promo.activeTimeEnd;
    if (s == null || e == null) return 'Todo el día';
    String fmt(String t) => t.length >= 5 ? t.substring(0, 5) : t;
    return '${fmt(s)} – ${fmt(e)}';
  }

  String _days() {
    if (promo.activeDays.isEmpty || promo.activeDays.length == 7) return 'Todos los días';
    return Es.days.keys.where(promo.activeDays.contains).map((d) => Es.days[d]!).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final active = promo.isCurrentlyActive;
    final left = promo.remainingRedemptions;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height * 0.5),
      padding: EdgeInsets.fromLTRB(24, 28, 24, 24 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LogoAvatar(promo.businessLogo, size: 46, radius: 15),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(promo.businessName ?? '',
                        style: const TextStyle(
                            fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w600, color: Soft.ink)),
                    Text(
                      [
                        Es.category(promo.businessCategory),
                        if (distance.isNotEmpty) 'a $distance',
                      ].where((s) => s.isNotEmpty).join('  ·  '),
                      style: Soft.label,
                    ),
                  ],
                ),
              ),
              SoftIconButton(icon: Icons.map_outlined, size: 44, onTap: onMap),
            ],
          ),
          const SizedBox(height: 22),
          Text(promo.title,
              style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 24,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: Soft.ink)),
          if (promo.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(promo.description,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontSize: 14, height: 1.6, color: AppTheme.textSecondary)),
          ],
          const SizedBox(height: 16),
          GestureDetector(
            onTap: onPhoto,
            child: Photo(promo.imageUrl, height: 180, width: double.infinity, radius: BorderRadius.circular(24)),
          ),
          if (promo.originalPriceLabel != null && promo.discountedPriceLabel != null) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(promo.discountedPriceLabel!,
                    style: const TextStyle(
                        fontFamily: 'Poppins', fontSize: 28, fontWeight: FontWeight.w800, color: Soft.ink)),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(promo.originalPriceLabel!,
                      style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          color: Soft.muted,
                          decoration: TextDecoration.lineThrough)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                    icon: Icons.schedule_rounded, value: _hours(), caption: _days(), color: Soft.blueTile),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoTile(
                  icon: Icons.event_available_rounded,
                  value: DateFormat('d MMM', 'es').format(promo.endsAt),
                  caption: 'termina',
                  color: Soft.skyTile,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoTile(
                  icon: Icons.groups_rounded,
                  value: left != null ? '$left' : '${promo.currentRedemptions}',
                  caption: left != null ? 'disponibles' : 'canjeadas',
                  color: Soft.greyTile,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text('Bueno saber', style: Soft.section),
          const SizedBox(height: 10),
          const _Term('Muestra el código en caja antes de pagar.'),
          const _Term('Tu cupón se guarda en la app (Cupones) y funciona sin internet.'),
          _Term('${promo.maxPerUser} por persona. No acumulable con otras promociones.'),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: active && !claiming ? onClaim : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Soft.brand,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Soft.greyTile,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              ),
              child: claiming
                  ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Text(active ? 'Canjear ${promo.discountLabel}' : 'No disponible ahora',
                      style: const TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String caption;
  final Color color;
  const _InfoTile({required this.icon, required this.value, required this.caption, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, size: 17, color: Soft.ink),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
          ),
          Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: Soft.label.copyWith(fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _Term extends StatelessWidget {
  final String text;
  const _Term(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 7, right: 10),
            width: 6,
            height: 6,
            decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
          ),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontSize: 13.5, height: 1.5, color: AppTheme.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback onBack;
  const _ErrorState({required this.onRetry, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.white),
              const SizedBox(height: 14),
              const Text('No pudimos cargar esta oferta',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 20),
              WhitePillButton(label: 'Reintentar', icon: Icons.refresh_rounded, onTap: onRetry),
              TextButton(
                onPressed: onBack,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Volver', style: TextStyle(fontFamily: 'Poppins')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
