import 'package:flutter/material.dart';
import '../config/es.dart';
import '../config/theme.dart';
import '../models/promotion.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/gamification.dart';
import 'gamification_ui.dart';
import 'soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// Discount tag: Promofy blue with white bold text ("-30%", "2x1").
class DiscountTag extends StatelessWidget {
  final String label;
  final bool onPhoto;
  const DiscountTag(this.label, {super.key, this.onPhoto = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Soft.accent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Jakarta',
          fontSize: 12,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

String dealMeta(Promotion p) => [
      if ((p.businessName ?? '').isNotEmpty) p.businessName!,
      if (p.businessCategory != null) Es.category(p.businessCategory),
      if (p.formattedDistance.isNotEmpty) p.formattedDistance,
    ].join(' · ');

/// Photo-first card: 16:10 image with the discount on it, text on white below.
/// Used in carousels (fixed width) and full-width lists.
class DealCard extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onTap;
  final double? width;
  final double imageHeight;
  final bool hero;
  const DealCard({
    super.key,
    required this.promo,
    required this.onTap,
    this.width,
    this.imageHeight = 150,
    this.hero = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = promo;
    final photo = Photo(p.imageUrl, radius: BorderRadius.circular(14), fallbackIcon: AppTheme.categoryIcon(p.businessCategory ?? 'other'));
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.white,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: imageHeight,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    hero ? Hero(tag: 'promo-${p.id}', child: photo) : photo,
                    Positioned(left: 10, top: 10, child: DiscountTag(p.discountLabel, onPhoto: true)),
                    if (p.minLevel > 1)
                      Positioned(left: 10, bottom: 10, child: DealLevelTag(minLevel: p.minLevel)),
                    if (p.isLowStock)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                          child: Text(tr('Quedan {0}', [p.remainingRedemptions]),
                              style: const TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.errorColor)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LogoAvatar(p.businessLogo, size: 36, radius: 10),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'Jakarta',
                                fontSize: 15,
                                height: 1.3,
                                fontWeight: FontWeight.w600,
                                color: Soft.ink)),
                        const SizedBox(height: 1),
                        Text(dealMeta(p),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact list row: square photo, title, business · category · distance, tag.
class DealRow extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onTap;
  const DealRow({super.key, required this.promo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = promo;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Photo(p.imageUrl, width: 72, height: 72, radius: BorderRadius.circular(12), fallbackIcon: AppTheme.categoryIcon(p.businessCategory ?? 'other')),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 14.5,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                          color: Soft.ink)),
                  const SizedBox(height: 3),
                  Text(dealMeta(p),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      DiscountTag(p.discountLabel),
                      if (p.minLevel > 1) ...[const SizedBox(width: 6), DealLevelTag(minLevel: p.minLevel)],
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

/// Section title with an optional "Ver todo" link.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets padding;
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(20, 28, 8, 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(child: Text(title, style: Soft.section)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
                textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              child: Text(action!),
            ),
        ],
      ),
    );
  }
}

/// Centered empty/error state: icon, title, body and one action.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 0),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: Soft.blueTile, shape: BoxShape.circle),
            child: Icon(icon, color: AppTheme.primaryColor, size: 28),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: Soft.ink)),
          const SizedBox(height: 6),
          Text(body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'Jakarta', fontSize: 13.5, height: 1.5, color: AppTheme.textSecondary)),
          if (action != null) ...[
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: Soft.ink,
                side: const BorderSide(color: Color(0xFFD9DCE2)),
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600),
              ),
              child: Text(action!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pulsing grey block for loading skeletons.
class SkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;
  const SkeletonBox({super.key, required this.height, this.width, this.radius = 12});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        width: width,
        decoration: BoxDecoration(color: Soft.greyTile, borderRadius: BorderRadius.circular(radius)),
      );
}


/// Small "Nivel 3" tag on exclusive deals, locked or not for this customer.
class DealLevelTag extends ConsumerWidget {
  final int minLevel;
  const DealLevelTag({super.key, required this.minLevel});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      LevelTag(minLevel: minLevel, g: ref.watch(gamificationProvider).valueOrNull, dense: true);
}
