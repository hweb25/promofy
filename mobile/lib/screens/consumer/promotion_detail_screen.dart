import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';
import '../../providers/promotion_provider.dart';
import '../../widgets/soft_ui.dart';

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

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _claimOffer() async {
    HapticFeedback.mediumImpact();
    setState(() => _isClaiming = true);
    try {
      final service = ref.read(promotionServiceProvider);
      final result = await service.claimPromotion(widget.promotionId);
      if (result['success'] == true && mounted) {
        HapticFeedback.heavyImpact();
        context.push('/consumer/redemption/${result['redemption_id']}');
      } else if (mounted) {
        _snack(result['error']?.toString() ?? 'Could not claim this deal');
      }
    } catch (e) {
      if (mounted) _snack('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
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

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(promotionDetailProvider(widget.promotionId));
    final nearby = ref.watch(nearbyPromotionsProvider).valueOrNull ?? const <Promotion>[];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: const Color(0xFF9EC9FF),
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: Soft.skyGradient),
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator(color: Soft.ink, strokeWidth: 2.4)),
            error: (_, __) => _ErrorState(
              onRetry: () => ref.invalidate(promotionDetailProvider(widget.promotionId)),
              onBack: () => context.pop(),
            ),
            data: (p) {
              final idx = nearby.indexWhere((n) => n.id == p.id);
              final distance = idx >= 0 ? nearby[idx].formattedDistance : p.formattedDistance;
              final others = nearby.where((n) => n.id != p.id).toList();
              final next = others.isEmpty
                  ? null
                  : (idx >= 0 && idx + 1 < nearby.length ? nearby[idx + 1] : others.first);
              return _body(p, distance, next);
            },
          ),
        ),
      ),
    );
  }

  Widget _body(Promotion p, String distance, Promotion? next) {
    final size = MediaQuery.of(context).size;
    final heroH = (size.height * 0.62).clamp(440.0, 600.0);
    final words = p.discountLabel.split(' ');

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
                    background: Colors.white.withOpacity(0.45),
                    onTap: () => context.canPop() ? context.pop() : context.go('/consumer'),
                  ),
                  const Expanded(
                    child: Text('Deals',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w500, color: Soft.ink)),
                  ),
                  SoftIconButton(
                    icon: Icons.ios_share_rounded,
                    background: Colors.white.withOpacity(0.45),
                    onTap: () => Share.share(
                        '${p.discountLabel} at ${p.businessName ?? 'Promofy'}: ${p.title} — found on Promofy'),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: heroH,
            child: Stack(
              children: [
                // Big photo, bleeding off the left edge like the athlete cut-out.
                Positioned(
                  left: 0,
                  top: 24,
                  bottom: 30,
                  width: size.width * 0.56,
                  child: Hero(
                    tag: 'promo-${p.id}',
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.horizontal(right: Radius.circular(40)),
                        boxShadow: [
                          BoxShadow(
                              color: const Color(0xFF1A45B5).withOpacity(0.25),
                              blurRadius: 40,
                              offset: const Offset(10, 20)),
                        ],
                      ),
                      child: Photo(p.imageUrl,
                          radius: const BorderRadius.horizontal(right: Radius.circular(40))),
                    ),
                  ),
                ),
                Positioned(
                  left: size.width * 0.56 + 18,
                  right: 20,
                  top: 24,
                  bottom: 30,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (next == null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: LogoAvatar(p.businessLogo, size: 86, radius: 26),
                        )
                      else
                        GestureDetector(
                          onTap: () => context.pushReplacement('/consumer/promotion/${next.id}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                  child: Photo(next.imageUrl,
                                      width: 84, height: 84, radius: BorderRadius.circular(24)),
                                ),
                              ).animate().fadeIn(delay: 150.ms).scale(begin: const Offset(0.9, 0.9)),
                              const SizedBox(height: 12),
                              Text('Next',
                                  style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12.5,
                                      color: Soft.ink.withOpacity(0.55))),
                              Text(next.businessName ?? next.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 14,
                                      height: 1.25,
                                      fontWeight: FontWeight.w600,
                                      color: Soft.ink)),
                            ],
                          ),
                        ),
                      const Spacer(),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          words.join('\n'),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 42,
                            height: 1.0,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.2,
                            color: Soft.ink,
                          ),
                        ),
                      ).animate().fadeIn(delay: 100.ms, duration: 500.ms).slideX(begin: 0.15, end: 0),
                      const SizedBox(height: 10),
                      Text(p.businessName ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Soft.ink.withOpacity(0.75))),
                      const SizedBox(height: 22),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: WhitePillButton(
                          label: 'Claim',
                          loading: _isClaiming,
                          onTap: p.isCurrentlyActive ? _claimOffer : null,
                        ),
                      ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.3, end: 0),
                    ],
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _showDetails,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                children: [
                  const Icon(Icons.keyboard_arrow_up_rounded, color: Soft.ink, size: 22)
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .moveY(begin: 0, end: -4, duration: 900.ms),
                  const Text('View deal',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontSize: 14, fontWeight: FontWeight.w500, color: Soft.ink)),
                ],
              ),
            ),
          ),
          _DetailsSheet(
            key: _detailsKey,
            promo: p,
            distance: distance,
            claiming: _isClaiming,
            onClaim: _claimOffer,
            onMap: () => context.go('/consumer/map'),
          ),
        ],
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
  const _DetailsSheet({
    super.key,
    required this.promo,
    required this.distance,
    required this.claiming,
    required this.onClaim,
    required this.onMap,
  });

  String _hours() {
    final s = promo.activeTimeStart, e = promo.activeTimeEnd;
    if (s == null || e == null) return 'All day';
    String fmt(String t) => t.length >= 5 ? t.substring(0, 5) : t;
    return '${fmt(s)} – ${fmt(e)}';
  }

  String _days() {
    const order = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
    if (promo.activeDays.isEmpty || promo.activeDays.length == 7) return 'Every day';
    final d = order.where(promo.activeDays.contains).map((x) => x[0].toUpperCase() + x.substring(1, 3));
    return d.join(', ');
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
                        if ((promo.businessCategory ?? '').isNotEmpty)
                          promo.businessCategory![0].toUpperCase() + promo.businessCategory!.substring(1),
                        if (distance.isNotEmpty) '$distance away',
                      ].join('  ·  '),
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
                  value: DateFormat('MMM d').format(promo.endsAt),
                  caption: 'ends',
                  color: Soft.mintTile,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoTile(
                  icon: Icons.groups_rounded,
                  value: left != null ? '$left' : '${promo.currentRedemptions}',
                  caption: left != null ? 'left' : 'claimed',
                  color: Soft.greyTile,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text('Good to know', style: Soft.section),
          const SizedBox(height: 10),
          _Term('Show the code at the counter before paying.'),
          _Term('Your code is valid for 30 minutes after claiming.'),
          _Term('${promo.maxPerUser} per person. Can\'t be combined with other offers.'),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: active && !claiming ? onClaim : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Soft.ink,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Soft.greyTile,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              ),
              child: claiming
                  ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Text(active ? 'Claim ${promo.discountLabel}' : 'Not available right now',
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
              const Icon(Icons.wifi_off_rounded, size: 48, color: Soft.ink),
              const SizedBox(height: 14),
              const Text("We couldn't load this deal",
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 17, fontWeight: FontWeight.w700, color: Soft.ink)),
              const SizedBox(height: 20),
              WhitePillButton(label: 'Try again', icon: Icons.refresh_rounded, onTap: onRetry),
              TextButton(
                onPressed: onBack,
                style: TextButton.styleFrom(foregroundColor: Soft.ink),
                child: const Text('Go back', style: TextStyle(fontFamily: 'Poppins')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
