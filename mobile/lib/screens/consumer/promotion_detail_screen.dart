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
import '../../widgets/swipe_deck.dart';

/// Deal screen: a stack of cards, one per nearby deal. Swipe the card away
/// (either way) for the next one, the rewind button brings the last one back;
/// tap the photo to open it full screen, scroll up for the full details.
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
  final _deck = GlobalKey<SwipeDeckState<Promotion>>();
  String? _currentId;

  @override
  void initState() {
    super.initState();
    _currentId = widget.promotionId;
  }

  @override
  void dispose() {
    _scroll.dispose();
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

  Widget _body(List<Promotion> deals, int index, Promotion shown, String distance) {
    final size = MediaQuery.sizeOf(context);
    final photoH = (size.width * 1.0).clamp(300.0, 460.0);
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

    return SingleChildScrollView(
      controller: _scroll,
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Card stack: swipe the card away for the next deal nearby ──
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: SizedBox(
              height: photoH,
              child: SwipeDeck<Promotion>(
                key: _deck,
                items: deals,
                index: index,
                onChanged: (i) => setState(() => _currentId = deals[i].id),
                onTap: _openPhoto,
                cardBuilder: (_, d, isTop) => _DealCard(promo: d, isTop: isTop),
              ),
            ),
          ),
          // Room for the cards peeking out under the top one.
          SizedBox(height: deals.length > 1 ? 34 : 8),
          _DetailsSheet(
            key: _detailsKey,
            promo: shown,
            distance: distance,
            hasMore: deals.length > 1,
            onMap: () => context.go('/consumer/map'),
          ),
        ],
      ),
    );
  }
}

/// Full-screen photo with pinch-to-zoom. Tap the X or swipe down to close.
/// One card of the stack: the deal's photo with its discount, title and place.
class _DealCard extends StatelessWidget {
  final Promotion promo;
  final bool isTop;
  const _DealCard({required this.promo, required this.isTop});

  @override
  Widget build(BuildContext context) {
    final photo = LayoutBuilder(
      builder: (_, c) => Photo(promo.imageUrl, width: c.maxWidth, height: c.maxHeight),
    );
    final distance = promo.distanceMeters != null ? Es.distance(promo.distanceMeters) : null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: isTop
            ? const [BoxShadow(color: Color(0x2E111215), blurRadius: 28, offset: Offset(0, 14))]
            : const [BoxShadow(color: Color(0x14111215), blurRadius: 12, offset: Offset(0, 6))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            isTop ? Hero(tag: 'promo-${promo.id}', child: photo) : photo,
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x00000000), Color(0xB3000000)],
                  stops: [0, 0.5, 1],
                ),
              ),
            ),
            Positioned(top: 16, left: 16, child: DiscountTag(promo.discountLabel)),
            Positioned(
              left: 18,
              right: 18,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(promo.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 22,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                    [if (promo.businessName != null) promo.businessName!, if (distance != null) 'a $distance'].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xE6FFFFFF)),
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
  const _DetailsSheet({
    super.key,
    required this.promo,
    required this.distance,
    required this.hasMore,
    required this.onMap,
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
