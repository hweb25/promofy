import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../config/es.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';
import '../../providers/auth_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../services/coupon_wallet.dart';
import '../../services/supabase_service.dart';
import '../../widgets/birthday_sheet.dart';
import '../../widgets/deal_tiles.dart';
import '../../widgets/soft_ui.dart';
import '../../widgets/share_deal.dart';
import '../../services/favorites.dart';
import '../../providers/business_page_provider.dart';
import '../../models/business_page.dart';
import '../../widgets/report_sheet.dart';
import '../../widgets/swipe_deck.dart';
import '../../widgets/complete_plan.dart';
import '../../widgets/ordering_ui.dart';
import '../../services/gamification.dart';
import '../../widgets/gamification_ui.dart';
import 'package:promofy/config/i18n.dart';

/// Deal screen: a stack of cards, one per nearby deal. Swipe the card away
/// (either way) for the next one, the rewind button brings the last one back;
/// tap the photo to open it full screen, tap the card for the full details.
class PromotionDetailScreen extends ConsumerStatefulWidget {
  final String promotionId;
  /// Claim the coupon right away (the notification's «Quiero mi cupón»).
  final bool claimNow;
  const PromotionDetailScreen({super.key, required this.promotionId, this.claimNow = false});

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
    if (widget.claimNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _claim(widget.promotionId);
      });
    }
  }

  void _orderWith(Promotion p, String mode) =>
      context.push('/consumer/order/${p.businessId}?mode=$mode&promo=${p.id}');

  void _bookWith(Promotion p) => context.push(
      '/consumer/book/${p.businessId}?promo=${p.id}${p.menuItemId != null ? '&service=${p.menuItemId}' : ''}');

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
    var needsBirthday = false;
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
      if (result['needs_birthday'] == true) {
        needsBirthday = true;
      } else if (err.toLowerCase().contains('already')) {
        // Older server: it refuses a second claim, so find the coupon we have.
        await wallet.sync();
        final again = wallet.activeFor(id);
        if (again != null && mounted) {
          context.push('/consumer/redemption/${again.id}');
          return;
        }
      }
      if (needsBirthday) {
        // Asked below, once the spinner is gone.
      } else if (err.startsWith('Inicia sesión')) {
        _askToSignIn();
      } else {
        _snack(claimErrorEs(err));
      }
    } catch (e) {
      if (!mounted) return;
      final m = e.toString();
      if (m.contains('consumer_id') || m.contains('JWT')) {
        _askToSignIn();
      } else if (m.contains('level_required')) {
        ref.invalidate(gamificationProvider);
        _snack(tr('Esta oferta es exclusiva para clientes de un nivel más alto. Sigue usando Promofy para desbloquearla.'));
      } else {
        _snack(tr('Uy, no se pudo canjear la oferta. Checa tu conexión y vuelve a intentar.'));
      }
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
    // Birthday deal and we don't know their birthday yet: ask, then try again.
    if (needsBirthday && mounted) {
      final saved = await askBirthday(context, ref,
          reason: tr('Esta oferta es para la semana de tu cumple. Dinos tu día y mes (sin año) y te damos tu cupón.'));
      if (saved && mounted) await _claim(id);
    }
  }

  /// "¡Me late!": keep the deal in Cupones › Me laten.
  void _like(Promotion p, {bool fromHeart = false}) {
    final favs = ref.read(favoritesProvider.notifier);
    if (fromHeart && favs.has(p.id)) {
      favs.remove(p.id);
      HapticFeedback.selectionClick();
      _snack(tr('La quitaste de «Me laten»'));
      return;
    }
    favs.add(p);
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr('¡Te latió! La guardamos en Cupones › Me laten'),
            style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500)),
        backgroundColor: Soft.ink,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        action: SnackBarAction(
          label: tr('Ver'),
          textColor: const Color(0xFF8FB5FF),
          onPressed: () => context.go('/consumer/coupons?tab=likes'),
        ),
      ));
  }

  /// The business's own page (details, menu, its other deals).
  Future<void> _openBusiness(Promotion p) async {
    HapticFeedback.selectionClick();
    var id = p.businessId;
    if (id.isEmpty) {
      try {
        id = (await ref.read(promotionDetailProvider(p.id).future)).businessId;
      } catch (_) {}
    }
    if (!mounted || id.isEmpty) return;
    context.push('/consumer/business/$id', extra: p);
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
              Text(tr('Inicia sesión para canjear'),
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: Soft.ink)),
              const SizedBox(height: 8),
              Text(
                tr('Tus cupones se guardan en tu cuenta y en este cel, para enseñarlos en el negocio cuando quieras.'),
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
                  child: Text(tr('Iniciar sesión')),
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
          final game = ref.watch(gamificationProvider).valueOrNull;
          // Exclusive deal and the customer's level is lower: show how to get there.
          final locked = shown.minLevel > 1 && game != null && !game.canUse(shown.minLevel);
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  // Also usable on a pickup / delivery order or an appointment.
                  if (active && shown.inStore && shown.orderable) ...[
                    OrderButtons(
                      onPickup: shown.forPickup ? () => _orderWith(shown, 'pickup') : null,
                      onDelivery: shown.forDelivery ? () => _orderWith(shown, 'delivery') : null,
                      onBook: shown.forAppointment ? () => _bookWith(shown) : null,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (shown.minLevel > 1) ...[
                    Row(
                      children: [
                        LevelTag(minLevel: shown.minLevel, g: game),
                        if (locked) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr('Te faltan {0} pts', ['${levelNumbered(shown.minLevel).minPoints - game.points}']),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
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
                                ? tr('antes {0}', [shown.originalPriceLabel])
                                : active
                                    ? (!shown.inStore
                                        ? tr('Al pedir en la app')
                                        : shown.isBirthday
                                            ? tr('En tu semana de cumple')
                                            : tr('Cupón gratis'))
                                    : tr('Ahorita no está disponible'),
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
                            onPressed: !active || _isClaiming
                                ? null
                                : locked
                                    ? () => showPointsSheet(context, game)
                                : shown.inStore
                                    ? () => _claim(shown.id)
                                    : shown.forPickup || shown.forDelivery
                                        ? () => _orderWith(shown, shown.forPickup ? 'pickup' : 'delivery')
                                        : shown.forAppointment
                                            ? () => _bookWith(shown)
                                            : null,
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
                                : Text(
                                    !active
                                        ? tr('No disponible')
                                        : locked
                                            ? tr('Cómo desbloquearla')
                                        : shown.inStore
                                            ? tr('¡Quiero mi cupón!')
                                            : shown.forPickup || shown.forDelivery
                                                ? tr('Pedir con esta promo')
                                                : shown.forAppointment
                                                    ? tr('Agendar con esta promo')
                                                    : tr('No disponible'),
                                    style: const TextStyle(
                                        fontFamily: 'Jakarta', fontSize: 15.5, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ],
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
              onBusiness: () {
                Navigator.of(ctx).pop();
                _openBusiness(full);
              },
              onDeal: (d) {
                Navigator.of(ctx).pop();
                context.push('/consumer/promotion/${d.id}');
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

    Widget roundButton(IconData icon, String tip, VoidCallback onTap, {Color? color}) => Material(
          color: Soft.grey,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Tooltip(
              message: tip,
              child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 22, color: color ?? Soft.ink)),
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
              roundButton(Icons.arrow_back_rounded, tr('Atrás'),
                  () => context.canPop() ? context.pop() : context.go('/consumer')),
              const Spacer(),
              if (deals.length > 1) ...[
                Text('${index + 1} / ${deals.length}',
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: Soft.ink)),
                const SizedBox(width: 8),
                roundButton(Icons.replay_rounded, tr('Anterior'), () => _deck.currentState?.rewind()),
                const SizedBox(width: 8),
              ],
              Consumer(builder: (_, ref, __) {
                final liked = ref.watch(favoritesProvider).any((p) => p.id == shown.id);
                return roundButton(
                  liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  liked ? tr('Quitar de Me laten') : tr('Me late'),
                  () => _like(shown, fromHeart: true),
                  color: liked ? const Color(0xFFE5484D) : null,
                );
              }),
              const SizedBox(width: 8),
              Builder(
                builder: (ctx) => roundButton(Icons.adaptive.share, tr('Compartir'), () => shareDeal(ctx, shown)),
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
              onSwiped: (d, right) {
                if (right) _like(ref.read(promotionDetailProvider(d.id)).valueOrNull ?? d);
              },
              overlayBuilder: (_, progress) => _SwipeStamps(progress: progress),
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
                  onBusiness: () => _openBusiness(promo),
                );
              },
            ),
          ),
        ),
        // "Completa tu plan": the best next stop near this business.
        CompletePlanStrip(
          deal: shown,
          onOpen: (d) => context.push('/consumer/promotion/${d.id}'),
        ),
        // Same as swiping: left = another day, right = I like it.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: _SwipeButton(
                  icon: Icons.close_rounded,
                  label: tr('Otro día'),
                  onTap: () => _deck.currentState?.swipe(right: false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SwipeButton(
                  icon: Icons.favorite_rounded,
                  label: tr('¡Me late!'),
                  like: true,
                  onTap: () => _deck.currentState?.swipe(right: true),
                ),
              ),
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
  final VoidCallback onBusiness;
  const _DealCard({
    required this.promo,
    required this.isTop,
    required this.distance,
    required this.onPhoto,
    required this.onDetails,
    required this.onBusiness,
  });

  String get _hours {
    final s = promo.activeTimeStart, e = promo.activeTimeEnd;
    if (s == null || e == null) return tr('Todo el día');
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
                      GestureDetector(
                        onTap: onBusiness,
                        behavior: HitTestBehavior.opaque,
                        child: Row(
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
                            Text(tr('Ver negocio'),
                                style: TextStyle(
                                    fontFamily: 'Jakarta', fontSize: 12.5, fontWeight: FontWeight.w600, color: Soft.accentDeep)),
                            const Icon(Icons.chevron_right_rounded, size: 18, color: Soft.accentDeep),
                          ],
                        ),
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
                      // The rest of the room: the full description and, when
                      // it fits, a few words about the business.
                      Expanded(child: _CardBody(promo: promo, onBusiness: onBusiness)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _Fact(Icons.schedule_rounded, _hours),
                          _Fact(Icons.event_outlined, tr('Hasta {0}', [DateFormat('d MMM', dateLocale).format(promo.endsAt)])),
                          if (left != null) _Fact(Icons.confirmation_number_outlined, tr('{0} disponibles', [left]), warn: promo.isLowStock),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: onDetails,
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(tr('Detalles y condiciones'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontFamily: 'Jakarta',
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.primaryColor)),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(Icons.keyboard_arrow_up_rounded, size: 18, color: AppTheme.primaryColor),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          ShareDealButton(promo: promo, compact: true),
                        ],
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

/// "¡ME LATE!" / "OTRO DÍA" stamped on the card while it's dragged.
class _SwipeStamps extends StatelessWidget {
  final double progress;
  const _SwipeStamps({required this.progress});

  @override
  Widget build(BuildContext context) {
    final right = progress > 0;
    final o = ((progress.abs() - 0.15) / 0.6).clamp(0.0, 1.0);
    if (o == 0) return const SizedBox.shrink();
    final color = right ? const Color(0xFF14B85C) : const Color(0xFF6B7080);
    return Align(
      alignment: right ? const Alignment(-0.75, -0.72) : const Alignment(0.75, -0.72),
      child: Opacity(
        opacity: o,
        child: Transform.rotate(
          angle: right ? -0.22 : 0.22,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              border: Border.all(color: color, width: 3.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(right ? Icons.favorite_rounded : Icons.schedule_rounded, color: color, size: 24),
                const SizedBox(width: 6),
                Text(right ? tr('¡ME LATE!') : tr('OTRO DÍA'),
                    style: TextStyle(
                        fontFamily: 'Jakarta', fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 0.5, color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool like;
  final VoidCallback onTap;
  const _SwipeButton({required this.icon, required this.label, required this.onTap, this.like = false});

  @override
  Widget build(BuildContext context) {
    final fg = like ? const Color(0xFFE5484D) : Soft.ink;
    return Material(
      color: like ? const Color(0xFFFFEEF0) : Soft.grey,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: SizedBox(
          height: 42,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The description, then the business blurb if there's room for all of it,
/// else a one-line link to the business, else just the (faded) description.
class _CardBody extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onBusiness;
  const _CardBody({required this.promo, required this.onBusiness});

  static const _descStyle = TextStyle(fontFamily: 'Jakarta', fontSize: 14, height: 1.5, color: Color(0xFF4A4F5C));

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      var descH = 0.0;
      if (promo.description.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(text: promo.description, style: _descStyle),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: c.maxWidth);
        descH = tp.height + 6;
        tp.dispose();
      }
      final room = c.maxHeight - descH;
      final hasAbout = promo.businessDescription != null || promo.businessAddress != null;
      final Widget extra;
      if (room >= 128 && hasAbout) {
        extra = Padding(padding: const EdgeInsets.only(top: 12), child: _AboutBlurb(promo: promo, onTap: onBusiness));
      } else if (room >= 40) {
        extra = GestureDetector(
          onTap: onBusiness,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: EdgeInsets.only(top: 10, bottom: 4),
            child: Row(
              children: [
                Icon(Icons.restaurant_menu_rounded, size: 16, color: Soft.accentDeep),
                SizedBox(width: 6),
                Flexible(
                  child: Text(tr('Ver menú, horario y más ofertas'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: Soft.accentDeep)),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: Soft.accentDeep),
              ],
            ),
          ),
        );
      } else {
        extra = const SizedBox.shrink();
      }
      return _FadeOut(
        fade: descH > c.maxHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (promo.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(promo.description, style: _descStyle),
            ],
            extra,
          ],
        ),
      );
    });
  }
}

/// Fades the bottom of [child] out when it's taller than the room it has.
class _FadeOut extends StatelessWidget {
  final Widget child;
  final bool fade;
  const _FadeOut({required this.child, this.fade = true});

  @override
  Widget build(BuildContext context) {
    final clipped = ClipRect(
      child: SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: child),
    );
    if (!fade) return clipped;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
        stops: [0, 0.86, 1],
      ).createShader(r),
      child: clipped,
    );
  }
}

/// A few words about the business, with a way to its page.
class _AboutBlurb extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onTap;
  const _AboutBlurb({required this.promo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final about = promo.businessDescription;
    final where = [promo.businessAddress, promo.businessCity].whereType<String>().join(', ');
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(color: Soft.skyTile, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (about != null)
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: tr('Sobre {0}: ', [promo.businessName ?? tr('el negocio')]),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Soft.ink)),
                  TextSpan(text: about),
                ]),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, height: 1.45, color: Color(0xFF4A4F5C)),
              ),
            if (where.isNotEmpty) ...[
              if (about != null) const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.place_outlined, size: 15, color: AppTheme.textSecondary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(where,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                  ),
                ],
              ),
            ],
            if (about != null || where.isNotEmpty) const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.restaurant_menu_rounded, size: 16, color: Soft.accentDeep),
                SizedBox(width: 6),
                Flexible(
                  child: Text(tr('Ver menú, horario y más ofertas'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: Soft.accentDeep)),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: Soft.accentDeep),
              ],
            ),
          ],
        ),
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
  final VoidCallback onBusiness;
  final ValueChanged<Promotion> onDeal;
  final VoidCallback? onReport;
  const _DetailsSheet({
    required this.promo,
    required this.distance,
    required this.hasMore,
    required this.onBusiness,
    required this.onDeal,
    this.onReport,
  });

  String _hours() {
    final s = promo.activeTimeStart, e = promo.activeTimeEnd;
    if (s == null || e == null) return tr('Todo el día');
    String fmt(String t) => t.length >= 5 ? t.substring(0, 5) : t;
    return '${fmt(s)} – ${fmt(e)}';
  }

  String _days() {
    if (promo.activeDays.isEmpty || promo.activeDays.length == 7) return tr('Todos los días');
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
          // Business row: opens its page
          InkWell(
            onTap: onBusiness,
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
                  Text(tr('Ver negocio'),
                      style: TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Soft.accentDeep)),
                  const Icon(Icons.chevron_right_rounded, size: 20, color: Soft.accentDeep),
                ],
              ),
            ),
          ),
          if (promo.description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(promo.description,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, height: 1.6, color: Color(0xFF4A4F5C))),
          ],
          const SizedBox(height: 16),
          ShareDealButton(promo: promo),
          const SizedBox(height: 20),
          // Facts: one bordered card, three rows
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Soft.line),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _InfoRow(icon: Icons.schedule_rounded, label: tr('Horario'), value: _hours(), caption: _days()),
                const Divider(height: 1, color: Soft.line, indent: 50),
                _InfoRow(
                  icon: Icons.event_outlined,
                  label: tr('Válida hasta'),
                  value: DateFormat(dpat("d 'de' MMMM"), dateLocale).format(promo.endsAt),
                ),
                const Divider(height: 1, color: Soft.line, indent: 50),
                _InfoRow(
                  icon: Icons.confirmation_number_outlined,
                  label: left != null ? tr('Disponibles') : tr('Canjeadas'),
                  value: left != null ? tr('{0} cupones', [left]) : '${promo.currentRedemptions}',
                  warn: promo.isLowStock,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(tr('Cómo funciona'), style: Soft.section),
          const SizedBox(height: 10),
          _Term(tr('Saca tu cupón y enseña el código en caja antes de pagar.')),
          _Term(tr('Se queda en Cupones y jala sin internet.')),
          _Term(tr('{0} por persona. No acumulable con otras promociones.', [promo.maxPerUser])),
          CompletePlanSection(deal: promo, onOpen: onDeal),
          if (promo.businessId.isNotEmpty) ...[
            const SizedBox(height: 26),
            _SheetBusiness(promo: promo, onBusiness: onBusiness, onDeal: onDeal),
          ],
          if (onReport != null) ...[
            const SizedBox(height: 18),
            TextButton.icon(
              onPressed: onReport,
              style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary, padding: EdgeInsets.zero),
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text(tr('Reportar esta promoción'),
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
          if (hasMore) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.swipe_rounded, size: 16, color: AppTheme.textSecondary),
                SizedBox(width: 6),
                Expanded(
                  child: Text(tr('Desliza: a la derecha si te late, a la izquierda para otro día'),
                      style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom of the details sheet: the business, its other deals and a taste of
/// its menu, with a way to its full page.
class _SheetBusiness extends ConsumerWidget {
  final Promotion promo;
  final VoidCallback onBusiness;
  final ValueChanged<Promotion> onDeal;
  const _SheetBusiness({required this.promo, required this.onBusiness, required this.onDeal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(businessPageProvider(promo.businessId)).valueOrNull;
    final name = page?.name ?? promo.businessName ?? tr('el negocio');
    final about = page?.description ?? promo.businessDescription;
    final where = page?.fullAddress ?? [promo.businessAddress, promo.businessCity].whereType<String>().join(', ');
    final now = DateTime.now();
    final open = page?.openAt(now);
    final status = page?.statusLabel(now);
    final others = page?.deals.where((d) => d.id != promo.id).toList() ?? const <Promotion>[];
    final menu = page?.menu.take(3).toList() ?? const <MenuItem>[];

    const body = TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, height: 1.5, color: Color(0xFF4A4F5C));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Sobre {0}', [name]), style: Soft.section, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(border: Border.all(color: Soft.line), borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (open != null) ...[
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: open ? AppTheme.successColor : const Color(0xFFD64545), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(open ? tr('Abierto') : tr('Cerrado'),
                        style: TextStyle(
                            fontFamily: 'Jakarta',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: open ? AppTheme.successColor : const Color(0xFFD64545))),
                    if (status != null)
                      Flexible(
                        child: Text(' · $status',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Color(0xFF4A4F5C))),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              if (about != null) ...[Text(about, style: body), const SizedBox(height: 10)],
              if (where.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.place_outlined, size: 17, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(where, style: body)),
                  ],
                ),
              if (menu.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(tr('DEL MENÚ'),
                    style: TextStyle(
                        fontFamily: 'Jakarta', fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Soft.muted)),
                const SizedBox(height: 4),
                for (final m in menu)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(m.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontFamily: 'Jakarta', fontSize: 13.5, fontWeight: FontWeight.w600, color: Soft.ink)),
                        ),
                        Text(page!.price(m.price),
                            style: const TextStyle(
                                fontFamily: 'Jakarta', fontSize: 13.5, fontWeight: FontWeight.w700, color: Soft.ink)),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(others.length == 1 ? tr('Otra oferta de aquí') : tr('Más ofertas de aquí'),
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
          const SizedBox(height: 10),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: others.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final d = others[i];
                return InkWell(
                  onTap: () => onDeal(d),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 250,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(border: Border.all(color: Soft.line), borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Photo(d.imageUrl,
                            width: 74,
                            height: 74,
                            radius: BorderRadius.circular(10),
                            fallbackIcon: AppTheme.categoryIcon(d.businessCategory ?? 'other')),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DiscountTag(d.discountLabel),
                              const SizedBox(height: 6),
                              Text(d.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontFamily: 'Jakarta',
                                      fontSize: 13.5,
                                      height: 1.3,
                                      fontWeight: FontWeight.w600,
                                      color: Soft.ink)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: onBusiness,
            icon: const Icon(Icons.storefront_rounded, size: 19),
            label: Text(tr('Ver negocio: menú, horario y más')),
            style: OutlinedButton.styleFrom(
              foregroundColor: Soft.ink,
              side: const BorderSide(color: Color(0xFFD9DCE2)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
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
              Text(tr('No pudimos cargar esta oferta'),
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: Soft.ink)),
              const SizedBox(height: 20),
              ElevatedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: Text(tr('Reintentar'))),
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
