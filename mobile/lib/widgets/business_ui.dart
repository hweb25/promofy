import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/promotion.dart';
import 'charts.dart';

/// Ink color shared with the web dashboard's dark surfaces.
const kInk = Color(0xFF111215);
const kInk2 = Color(0xFF2B2D33);

/// "active" may still be stored for a promo whose dates have passed or not started.
String effectivePromoStatus(Promotion p) {
  final now = DateTime.now();
  if (p.status == 'active' && p.endsAt.isBefore(now)) return 'expired';
  if (p.status == 'active' && p.startsAt.isAfter(now)) return 'scheduled';
  return p.status.isEmpty ? 'draft' : p.status;
}

Color promoStatusColor(String s) {
  switch (s) {
    case 'active':
      return AppTheme.secondaryColor;
    case 'paused':
      return AppTheme.warningColor;
    case 'scheduled':
      return const Color(0xFF2F6BFF);
    case 'draft':
      return AppTheme.infoColor;
    default:
      return AppTheme.textLight;
  }
}

class StatusPill extends StatelessWidget {
  final String status;
  final bool onDark;
  const StatusPill({super.key, required this.status, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final c = promoStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: onDark ? Colors.white : c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(
          status[0].toUpperCase() + status.substring(1),
          style: TextStyle(fontFamily: 'Jakarta', fontSize: 11, fontWeight: FontWeight.w700, color: onDark ? kInk : c),
        ),
      ]),
    );
  }
}

/// Image (or brand gradient) banner with the offer label — mirrors the dashboard cards.
class PromoBanner extends StatelessWidget {
  final String? imageUrl;
  final String offer;
  final double height;
  final BorderRadius radius;
  final Widget? topRight;
  final String? title;
  const PromoBanner({
    super.key,
    required this.imageUrl,
    required this.offer,
    this.height = 120,
    this.radius = const BorderRadius.vertical(top: Radius.circular(20)),
    this.topRight,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(fit: StackFit.expand, children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF5C8FFF), AppTheme.primaryColor], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
          ),
          if (imageUrl != null && imageUrl!.isNotEmpty)
            CachedNetworkImage(imageUrl: imageUrl!, fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox()),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.center, colors: [Color(0x99000000), Colors.transparent]),
            ),
          ),
          if (offer.isNotEmpty)
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
              child: Text(offer,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.primaryColor)),
            ),
          ),
          if (topRight != null) Positioned(top: 10, right: 10, child: topRight!),
          if (title != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Text(title!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white, height: 1.2)),
            ),
        ]),
      ),
    );
  }
}

/// Stat card with sparkline + trend chip.
class TrendStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final List<int>? series;
  final int? trend;
  final String? hint;
  const TrendStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.series,
    this.trend,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE9EBEF)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: Color.lerp(color, Colors.white, 0.82), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: kInk, size: 18),
          ),
          const Spacer(),
          if (trend != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: (trend! > 0 ? AppTheme.secondaryColor : trend! < 0 ? AppTheme.errorColor : AppTheme.textLight).withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${trend! > 0 ? '▲' : trend! < 0 ? '▼' : '•'} ${trend!.abs()}%',
                style: TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: trend! > 0 ? const Color(0xFF00824A) : trend! < 0 ? AppTheme.errorColor : AppTheme.textSecondary,
                ),
              ),
            ),
        ]),
        const Spacer(),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary, height: 1.15)),
              ),
              const SizedBox(height: 2),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
              if (hint != null)
                Text(hint!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 10, color: AppTheme.textLight)),
            ]),
          ),
          if (series != null && series!.length > 1) Sparkline(values: series!, color: kInk, width: 54, height: 26),
        ]),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Text(title, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: kInk))),
      if (action != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(foregroundColor: kInk),
          child: Text(action!, style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600)),
        ),
    ]);
  }
}

String pctLabel(int part, int whole) => whole == 0 ? '0%' : '${((part / whole) * 1000).round() / 10}%';

void showPromofySnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg, style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600)),
    backgroundColor: error ? AppTheme.errorColor : kInk,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
  ));
}
