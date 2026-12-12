import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../widgets/deal_tiles.dart';
import '../../widgets/soft_ui.dart';
import '../../widgets/report_sheet.dart';
import '../../widgets/swipe_deck.dart';

/// Deal screen: a stack of cards, one per nearby deal. Swipe the card away
/// (either way) for the next one, the rewind button brings the last one back;
/// tap the photo to open it full screen, tap the card for the full details.
class PromotionDetailScreen extends ConsumerStatefulWidget {
  final String promotionId;
  const PromotionDetailScreen({super.key, required this.promotionId});

  @override
  ConsumerState<PromotionDetailScreen> createState() => _PromotionDetailScreenState();
}

class _PromotionDetailScreenState extends ConsumerState<PromotionDetailScreen> {
  bool _isClaiming = false;
  final _deck = GlobalKey<SwipeDeckState<Promotion>>();
  String? _currentId;

  @override
  void initState() {
    super.initState();
    _currentId = widget.promotionId;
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
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: Soft.ink)),
              const SizedBox(height: 8),
              const Text(
                'Tus cupones se guardan en tu cuenta y en este teléfono, para mostrarlos en el negocio cuando quieras.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, height: 1.5, color: AppTheme.textSecondary),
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
      content: Text(msg, style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500)),
      backgroundColor: Soft.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ));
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
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: async.when(
        loading: () => const Scaffold(
          backgroundColor: Colors.white,
          body: Center(child: CircularProgressIndicator(color: AppTheme.primaryColor, strokeWidth: 2.4)),
        ),
        error: (_, __) => Scaffold(
          backgroundColor: Colors.white,
          body: _ErrorState(
            onRetry: () => ref.invalidate(promotionDetailProvider(widget.promotionId)),
            onBack: () => context.canPop() ? context.pop() : context.go('/consumer'),
          ),
        ),
        data: (opened) {
          final deals = _deals(opened, nearby);
          var index = deals.indexWhere((d) => d.id == _currentId);
          if (index < 0) index = 0;
          final current = deals[index];
          // Full record (hours, limits…) for the deal on screen; the
          // swipe list only carries the summary.
          final full = ref.watch(promotionDetailProvider(current.id)).valueOrNull;
          final shown = full ?? current;
          final distance = current.distanceMeters != null
              ? Es.distance(current.distanceMeters)
              : Es.distance(shown.distanceMeters);
          final active = shown.isCurrentlyActive;
          return Scaffold(
            backgroundColor: Colors.white,
            body: _body(deals, index, shown, distance),
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Soft.line)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shown.discountedPriceLabel ?? shown.discountLabel,
                              style: const TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 20,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: Soft.ink)),
                          Text(
                            shown.originalPriceLabel != null && shown.discountedPriceLabel != null
                                ? 'antes ${shown.originalPriceLabel}'
                                : active
                                    ? 'Cupón gratis'
                                    : 'No disponible ahora',
                            style: TextStyle(
                              fontFamily: 'Jakarta',
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              decoration: shown.originalPriceLabel != null && shown.discountedPriceLabel != null
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: active && !_isClaiming ? () => _claim(shown.id) : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Soft.greyTile,
                              disabledForegroundColor: AppTheme.textSecondary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: _isClaiming
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                                : Text(active ? 'Obtener cupón' : 'No disponible',
                                    style: const TextStyle(
                                        fontFamily: 'Jakarta', fontSize: 15.5, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Full details (hours, terms, map) in a sheet over the cards.
  void _openDetails(Promotion p, String distance, bool hasMore) {
    HapticFeedback.selectionClick();
    final full = ref.read(promotionDetailProvider(p.id)).valueOrNull ?? p;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: EdgeInsets.zero,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                  width: 40, height: 4, decoration: BoxDecoration(color: Soft.line, borderRadius: BorderRadius.circular(2))),
            ),
            _DetailsSheet(
              promo: full,
              distance: distance,
              hasMore: false,
              onMap: () {
                Navigator.of(ctx).pop();
                context.go('/consumer/map');
              },
              onReport: () {
                Navigator.of(ctx).pop();
                showReportSheet(context, full);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(List<Promotion> deals, int index, Promotion shown, String distance) {
    final top = MediaQuery.paddingOf(context).top;

    Widget roundButton(IconData icon, String tip, VoidCallback onTap) => Material(
          color: Soft.grey,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Tooltip(
              message: tip,
              child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 22, color: Soft.ink)),
            ),
          ),
        );

    String distanceOf(Promotion d) => d.distanceMeters != null ? Es.distance(d.distanceMeters) : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: top + 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              roundButton(Icons.arrow_back_rounded, 'Atrás',
                  () => context.canPop() ? context.pop() : context.go('/consumer')),
              const Spacer(),
              if (deals.length > 1) ...[
                Text('${index + 1} / ${deals.length}',
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: Soft.ink)),
                const SizedBox(width: 8),
                roundButton(Icons.replay_rounded, 'Anterior', () => _deck.currentState?.rewind()),
                const SizedBox(width: 8),
              ],
              roundButton(
                Icons.ios_share_rounded,
                'Compartir',
                () => Share.share(
                    '${shown.discountLabel} en ${shown.businessName ?? 'Promofy'}: ${shown.title} — encontrado en Promofy'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // ── The deck: each card is a whole promotion. Swipe it away (either
        // way) and the next one comes up from underneath. ──
        Expanded(
          child: Padding(
            // Room under the top card for the ones peeking out behind it.
            padding: EdgeInsets.fromLTRB(16, 0, 16, deals.length > 1 ? 30 : 8),
            child: SwipeDeck<Promotion>(
              key: _deck,
              items: deals,
              index: index,
              onChanged: (i) => setState(() => _currentId = deals[i].id),
              onTap: (d) => _openDetails(d, distanceOf(d), deals.length > 1),
              cardBuilder: (_, d, isTop) {
                // The card on top shows the full record once it has loaded.
                final full = isTop ? ref.watch(promotionDetailProvider(d.id)).valueOrNull : null;
                final promo = full ?? d;
                return _DealCard(
                  promo: promo,
                  isTop: isTop,
                  distance: distanceOf(d),
                  onPhoto: () => _openPhoto(promo),
                  onDetails: () => _openDetails(promo, distanceOf(d), deals.length > 1),
                );
              },
            ),
          ),
        ),
        if (deals.length > 1)
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.swipe_rounded, size: 16, color: AppTheme.textSecondary),
                SizedBox(width: 6),
                Text('Desliza la tarjeta para ver la siguiente oferta',
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
              ],
            ),
          ),
      ],
    );
  }
}

/// One whole promotion as a card: photo, business, offer, title and the key
/// facts. The deck moves the entire card when you swipe.
class _DealCard extends StatelessWidget {
  final Promotion promo;
  final bool isTop;
  final String distance;
  final VoidCallback onPhoto;
  final VoidCallback onDetails;
  const _DealCard({
    required this.promo,
    required this.isTop,
    required this.distance,
    required this.onPhoto,
    required this.onDetails,
  });

  String get _hours {
    final s = promo.activeTimeStart, e = promo.activeTimeEnd;
    if (s == null || e == null) return 'Todo el día';
    String f(String t) => t.length >= 5 ? t.substring(0, 5) : t;
    return '${f(s)}–${f(e)}';
  }

  @override
  Widget build(BuildContext context) {
    final meta = [Es.category(promo.businessCategory), if (distance.isNotEmpty) 'a $distance']
        .where((x) => x.isNotEmpty)
        .join(' · ');
    final left = promo.remainingRedemptions;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Soft.line),
        boxShadow: isTop
            ? const [BoxShadow(color: Color(0x2E111215), blurRadius: 30, offset: Offset(0, 16))]
            : const [BoxShadow(color: Color(0x14111215), blurRadius: 12, offset: Offset(0, 6))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: LayoutBuilder(builder: (context, c) {
          final photoH = (c.maxHeight * 0.5).clamp(150.0, 380.0);
          final roomy = c.maxHeight - photoH > 250;
          final photo = Photo(promo.imageUrl, width: c.maxWidth, height: photoH);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Photo (tap to open it full screen)
              SizedBox(
                height: photoH,
                child: GestureDetector(
                  onTap: onPhoto,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      isTop ? Hero(tag: 'promo-${promo.id}', child: photo) : photo,
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x33000000), Color(0x00000000), Color(0x00000000)],
                            stops: [0, 0.35, 1],
                          ),
                        ),
                      ),
                      Positioned(top: 14, left: 14, child: DiscountTag(promo.discountLabel, onPhoto: true)),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(color: Color(0x66000000), shape: BoxShape.circle),
                          child: const Icon(Icons.open_in_full_rounded, size: 17, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Text
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          LogoAvatar(promo.businessLogo, size: 36, radius: 10),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(promo.businessName ?? 'Promofy',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: Soft.ink)),
                                if (meta.isNotEmpty)
                                  Text(meta,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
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
                              fontFamily: 'Jakarta',
                              fontSize: 21,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: Soft.ink)),
                      if (promo.description.isNotEmpty && roomy) ...[
                        const SizedBox(height: 6),
                        Text(promo.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'Jakarta', fontSize: 13.5, height: 1.45, color: Color(0xFF4A4F5C))),
                      ],
                      const Spacer(),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _Fact(Icons.schedule_rounded, _hours),
                          _Fact(Icons.event_outlined, 'Hasta ${DateFormat("d MMM", 'es').format(promo.endsAt)}'),
                          if (left != null) _Fact(Icons.confirmation_number_outlined, '$left disponibles', warn: promo.isLowStock),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: onDetails,
                        behavior: HitTestBehavior.opaque,
                        child: const Row(
                          children: [
                            Text('Ver detalles y condiciones',
                                style: TextStyle(
                                    fontFamily: 'Jakarta',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryColor)),
                            SizedBox(width: 4),
                            Icon(Icons.keyboard_arrow_up_rounded, size: 18, color: AppTheme.primaryColor),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool warn;
  const _Fact(this.icon, this.text, {this.warn = false});

  @override
  Widget build(BuildContext context) {
    final color = warn ? const Color(0xFFD64545) : Soft.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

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
                                  fontFamily: 'Jakarta',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          Text('${p.discountLabel} · ${p.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontFamily: 'Jakarta', fontSize: 13, color: Colors.white.withOpacity(0.75))),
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
  final bool hasMore;
  final VoidCallback onMap;
  final VoidCallback? onReport;
  const _DetailsSheet({
    required this.promo,
    required this.distance,
    required this.hasMore,
    required this.onMap,
    this.onReport,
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
    final left = promo.remainingRedemptions;
    final meta = [
      Es.category(promo.businessCategory),
      if (distance.isNotEmpty) 'a $distance',
    ].where((s) => s.isNotEmpty).join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(promo.title,
              style: const TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 22,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: Soft.ink)),
          const SizedBox(height: 14),
          // Business row
          InkWell(
            onTap: onMap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  LogoAvatar(promo.businessLogo, size: 40, radius: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(promo.businessName ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'Jakarta', fontSize: 14.5, fontWeight: FontWeight.w600, color: Soft.ink)),
                        if (meta.isNotEmpty)
                          Text(meta,
                              style: const TextStyle(
                                  fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                  const Text('Ver en mapa',
                      style: TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor)),
                ],
              ),
            ),
          ),
          if (promo.description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(promo.description,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, height: 1.6, color: Color(0xFF4A4F5C))),
          ],
          const SizedBox(height: 20),
          // Facts: one bordered card, three rows
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Soft.line),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _InfoRow(icon: Icons.schedule_rounded, label: 'Horario', value: _hours(), caption: _days()),
                const Divider(height: 1, color: Soft.line, indent: 50),
                _InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Válida hasta',
                  value: DateFormat("d 'de' MMMM", 'es').format(promo.endsAt),
                ),
                const Divider(height: 1, color: Soft.line, indent: 50),
                _InfoRow(
                  icon: Icons.confirmation_number_outlined,
                  label: left != null ? 'Disponibles' : 'Canjeadas',
                  value: left != null ? '$left cupones' : '${promo.currentRedemptions}',
                  warn: promo.isLowStock,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Cómo funciona', style: Soft.section),
          const SizedBox(height: 10),
          const _Term('Obtén el cupón y muestra el código en caja antes de pagar.'),
          const _Term('Se guarda en Cupones y funciona sin internet.'),
          _Term('${promo.maxPerUser} por persona. No acumulable con otras promociones.'),
          if (onReport != null) ...[
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: onReport,
              style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary, padding: EdgeInsets.zero),
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: const Text('Reportar esta promoción',
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
          if (hasMore) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(Icons.swipe_rounded, size: 16, color: AppTheme.textSecondary),
                SizedBox(width: 6),
                Text('Desliza la tarjeta para ver más ofertas cerca',
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? caption;
  final bool warn;
  const _InfoRow({required this.icon, required this.label, required this.value, this.caption, this.warn = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Soft.ink),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
                Text(value,
                    style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: warn ? AppTheme.errorColor : Soft.ink)),
                if (caption != null)
                  Text(caption!,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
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
                    fontFamily: 'Jakarta', fontSize: 13.5, height: 1.5, color: AppTheme.textSecondary)),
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
              const Icon(Icons.wifi_off_rounded, size: 44, color: AppTheme.textSecondary),
              const SizedBox(height: 14),
              const Text('No pudimos cargar esta oferta',
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: Soft.ink)),
              const SizedBox(height: 20),
              ElevatedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Reintentar')),
              TextButton(
                onPressed: onBack,
                style: TextButton.styleFrom(foregroundColor: Soft.ink),
                child: const Text('Volver', style: TextStyle(fontFamily: 'Jakarta')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
