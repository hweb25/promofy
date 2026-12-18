import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../config/es.dart';
import '../config/theme.dart';
import '../models/promotion.dart';
import 'effects.dart';
import 'package:promofy/config/i18n.dart';

class PromotionCard extends StatelessWidget {
  final Promotion promotion;
  final VoidCallback onTap;
  /// When true, renders a compact horizontal-scroll variant.
  final bool compact;

  const PromotionCard({
    super.key,
    required this.promotion,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return compact ? _CompactCard(promotion: promotion, onTap: onTap) : _FullCard(promotion: promotion, onTap: onTap);
  }
}

// ── Full vertical card ────────────────────────────────────────────────────────
class _FullCard extends StatelessWidget {
  final Promotion promotion;
  final VoidCallback onTap;

  const _FullCard({required this.promotion, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.categoryColor(promotion.businessCategory ?? '');

    return PressableScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner / Image ─────────────────────────────────────────────
            SizedBox(
              height: 130,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Background – image or gradient
                  if (promotion.imageUrl != null)
                    CachedNetworkImage(
                      imageUrl: promotion.imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Shimmer.fromColors(
                        baseColor: const Color(0xFFE8E4F7),
                        highlightColor: Colors.white,
                        child: Container(color: Colors.white),
                      ),
                      errorWidget: (_, __, ___) => _GradientBanner(color: color),
                    )
                  else
                    _GradientBanner(color: color),

                  // Dark scrim for text readability
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.55),
                        ],
                        stops: const [0.3, 1.0],
                      ),
                    ),
                  ),

                  // Discount badge – top-left
                  Positioned(
                    top: 12,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: AppTheme.accentGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentColor.withOpacity(0.45),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        promotion.discountLabel,
                        style: const TextStyle(
                          fontFamily: 'Jakarta',
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),

                  // Distance badge – top-right
                  if (promotion.distanceMeters != null)
                    Positioned(
                      top: 12,
                      right: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on_rounded,
                                size: 11, color: Colors.white70),
                            const SizedBox(width: 3),
                            Text(
                              promotion.formattedDistance,
                              style: const TextStyle(
                                fontFamily: 'Jakarta',
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Timer badge
                  Positioned(
                    bottom: 10,
                    right: 14,
                    child: _TimerBadge(endsAt: promotion.endsAt),
                  ),
                ],
              ),
            ),

            // ── Card Body ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Row(
                children: [
                  // Business logo placeholder
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: color.withOpacity(0.2), width: 1.5),
                    ),
                    child: Icon(
                      AppTheme.categoryIcon(promotion.businessCategory ?? ''),
                      size: 20,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Business name + category + title
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          promotion.title,
                          style: const TextStyle(
                            fontFamily: 'Jakarta',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Text(
                              promotion.businessName ?? tr('Negocio local'),
                              style: const TextStyle(
                                fontFamily: 'Jakarta',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            if (promotion.businessCategory != null) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 3,
                                height: 3,
                                decoration: const BoxDecoration(
                                  color: AppTheme.textLight,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                Es.category(promotion.businessCategory),
                                style: TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 11,
                                  color: color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                        _MetaRow(promotion: promotion),
                      ],
                    ),
                  ),

                  // Claim action (Rappi-style); tapping the card opens the
                  // claim flow, so this reads as the call-to-action.
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      gradient: AppTheme.actionGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.secondaryColor.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      tr('Canjear'),
                      style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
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

// ── Compact card (horizontal scroll) ─────────────────────────────────────────
class _CompactCard extends StatelessWidget {
  final Promotion promotion;
  final VoidCallback onTap;

  const _CompactCard({required this.promotion, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.categoryColor(promotion.businessCategory ?? '');

    return PressableScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (promotion.imageUrl != null)
                    CachedNetworkImage(
                      imageUrl: promotion.imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Shimmer.fromColors(
                        baseColor: const Color(0xFFE8E4F7),
                        highlightColor: Colors.white,
                        child: Container(color: Colors.white),
                      ),
                      errorWidget: (_, __, ___) => _GradientBanner(color: color),
                    )
                  else
                    _GradientBanner(color: color),

                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black.withOpacity(0.5)],
                        stops: const [0.4, 1.0],
                      ),
                    ),
                  ),

                  // Discount badge
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: AppTheme.accentGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        promotion.discountLabel,
                        style: const TextStyle(
                          fontFamily: 'Jakarta',
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),

                  // Save / favourite (matches the Stitch card)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              tr('Favoritos llega muy pronto'),
                              style: TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontWeight: FontWeight.w500)),
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        ),
                      ),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.92),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.favorite_border_rounded,
                            size: 17, color: AppTheme.primaryColor),
                      ),
                    ),
                  ),

                  // Live expiry urgency (consistent with the full card)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: _TimerBadge(endsAt: promotion.endsAt),
                  ),
                ],
              ),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    promotion.title,
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: promotion.discountedPriceLabel != null
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    promotion.discountedPriceLabel!,
                                    style: const TextStyle(
                                      fontFamily: 'Jakarta',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  if (promotion.originalPriceLabel != null) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      promotion.originalPriceLabel!,
                                      style: const TextStyle(
                                        fontFamily: 'Jakarta',
                                        fontSize: 12,
                                        color: AppTheme.textLight,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ],
                                ],
                              )
                            : Text(
                                promotion.businessName ?? tr('Negocio local'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                      ),
                      if (promotion.distanceMeters != null)
                        Row(
                          children: [
                            const Icon(Icons.location_on_rounded,
                                size: 12, color: AppTheme.textLight),
                            Text(
                              promotion.formattedDistance,
                              style: const TextStyle(
                                fontFamily: 'Jakarta',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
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

// ── Gradient banner fallback ──────────────────────────────────────────────────
class _GradientBanner extends StatelessWidget {
  final Color color;
  const _GradientBanner({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withOpacity(0.6)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.storefront_rounded,
          size: 42,
          color: Colors.white.withOpacity(0.35),
        ),
      ),
    );
  }
}

// ── Timer badge ───────────────────────────────────────────────────────────────
class _TimerBadge extends StatefulWidget {
  final DateTime endsAt;
  const _TimerBadge({required this.endsAt});

  @override
  State<_TimerBadge> createState() => _TimerBadgeState();
}

class _TimerBadgeState extends State<_TimerBadge> {
  late Duration _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _scheduleTick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _updateRemaining() {
    final now = DateTime.now();
    _remaining = widget.endsAt.difference(now);
  }

  // Self-rescheduling tick: every second in the final hour (so minutes visibly
  // count down), every 30s otherwise, and it stops once the deal has expired.
  void _scheduleTick() {
    _timer?.cancel();
    if (_remaining.isNegative) return;
    final secs = _remaining.inMinutes < 60 ? 1 : 30;
    _timer = Timer(Duration(seconds: secs), () {
      if (!mounted) return;
      setState(_updateRemaining);
      _scheduleTick();
    });
  }

  String get _label {
    if (_remaining.isNegative) return tr('Expirada');
    if (_remaining.inDays >= 1) return tr('Quedan {0} d', [_remaining.inDays]);
    if (_remaining.inHours >= 1) return tr('Quedan {0} h', [_remaining.inHours]);
    return tr('Quedan {0} min', [_remaining.inMinutes]);
  }

  bool get _isUrgent => !_remaining.isNegative && _remaining.inHours < 3;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _isUrgent
            ? AppTheme.accentColor.withOpacity(0.9)
            : Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isUrgent ? Icons.local_fire_department_rounded : Icons.access_time_rounded,
            size: 10,
            color: Colors.white,
          ),
          const SizedBox(width: 3),
          Text(
            _label,
            style: const TextStyle(
              fontFamily: 'Jakarta',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Meta row: savings + social-proof/scarcity ─────────────────────────────────
// Surfaces the trust signals the data model already carries (price, redemptions)
// but the card previously hid. Renders nothing when there is no data to show.
class _MetaRow extends StatelessWidget {
  final Promotion promotion;
  const _MetaRow({required this.promotion});

  @override
  Widget build(BuildContext context) {
    final hasPrice = promotion.discountedPriceLabel != null &&
        promotion.originalPriceLabel != null;
    final lowStock = promotion.isLowStock;
    final claimed = promotion.currentRedemptions;
    final hasSocial = lowStock || claimed > 0;

    if (!hasPrice && !hasSocial) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          if (hasPrice) ...[
            Text(
              promotion.discountedPriceLabel!,
              style: const TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              promotion.originalPriceLabel!,
              style: const TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 12,
                color: AppTheme.textLight,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          ],
          const Spacer(),
          if (lowStock)
            _MetaChip(
              icon: Icons.local_fire_department_rounded,
              label: tr('Solo quedan {0}', [promotion.remainingRedemptions]),
              color: AppTheme.accentColor,
            )
          else if (claimed > 0)
            _MetaChip(
              icon: Icons.people_alt_rounded,
              label: tr('{0} canjeadas', [claimed]),
              color: AppTheme.textSecondary,
            ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MetaChip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
