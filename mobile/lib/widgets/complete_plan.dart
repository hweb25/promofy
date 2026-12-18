import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/theme.dart';
import '../models/promotion.dart';
import '../providers/promotion_provider.dart';
import '../services/plan_pairing.dart';
import 'soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// "Completa tu plan": deals at nearby businesses that go with the one the
/// user is looking at (café → pan dulce, comida → postre o bar…).

List<Promotion> _pool(WidgetRef ref) => ref.watch(nearbyAllPromotionsProvider).valueOrNull ?? const <Promotion>[];

String _offer(Promotion p) {
  final l = p.discountLabel;
  return l == p.title ? p.title : '$l · ${p.title}';
}

/// One line under a deal: the best next stop, tap to open it.
class CompletePlanStrip extends ConsumerWidget {
  final Promotion deal;
  final ValueChanged<Promotion> onOpen;
  const CompletePlanStrip({super.key, required this.deal, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picks = completeThePlan(deal, _pool(ref), max: 1);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SizeTransition(sizeFactor: a, axisAlignment: -1, child: child),
      ),
      child: picks.isEmpty
          ? const SizedBox(width: double.infinity, key: ValueKey('none'))
          : Padding(
              key: ValueKey(picks.first.deal.id),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _StripTile(pick: picks.first, onTap: () => onOpen(picks.first.deal)),
            ),
    );
  }
}

class _StripTile extends StatelessWidget {
  final PlanPick pick;
  final VoidCallback onTap;
  const _StripTile({required this.pick, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = pick.deal;
    return Material(
      color: Soft.skyTile,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
          child: Row(children: [
            Photo(d.imageUrl ?? d.businessLogo, width: 36, height: 36, radius: BorderRadius.circular(10)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(tr('Completa tu plan'),
                    style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        color: Soft.accentDeep)),
                Text(
                  tr('{0} en {1} · a {2}', [d.title, d.businessName ?? tr('un lugar cercano'), pick.distance]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: Soft.ink),
                ),
              ]),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: Soft.accentDeep, size: 20),
          ]),
        ),
      ),
    );
  }
}

/// In a deal's details: up to three next stops, with walking distance.
class CompletePlanSection extends ConsumerWidget {
  final Promotion deal;
  final ValueChanged<Promotion> onOpen;
  const CompletePlanSection({super.key, required this.deal, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picks = completeThePlan(deal, _pool(ref));
    if (picks.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Completa tu plan'), style: Soft.section),
        const SizedBox(height: 2),
        Text(
          tr('Ofertas a unos pasos de {0} que combinan con esta.', [deal.businessName ?? tr('aquí')]),
          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, height: 1.4, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 12),
        for (final p in picks)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PickRow(pick: p, onTap: () => onOpen(p.deal)),
          ),
      ]),
    );
  }
}

class _PickRow extends StatelessWidget {
  final PlanPick pick;
  final VoidCallback onTap;
  const _PickRow({required this.pick, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = pick.deal;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Soft.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            Photo(d.imageUrl ?? d.businessLogo, width: 64, height: 64, radius: BorderRadius.circular(12)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(pick.why,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 11.5, fontWeight: FontWeight.w700, color: Soft.accentDeep)),
                const SizedBox(height: 2),
                Text(_offer(d),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 14.5, height: 1.25, fontWeight: FontWeight.w700, color: Soft.ink)),
                const SizedBox(height: 3),
                Text(
                  [d.businessName ?? '', pick.distance, pick.walk].where((s) => s.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary),
                ),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textLight),
          ]),
        ),
      ),
    );
  }
}

/// In the deals list: pairs of deals that make a plan together.
class CompletePlanCarousel extends ConsumerWidget {
  final List<Promotion> deals;
  final ValueChanged<Promotion> onOpen;
  const CompletePlanCarousel({super.key, required this.deals, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pool = _pool(ref);
    final pairs = planPairs(deals, pool.isEmpty ? deals : pool);
    if (pairs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 26),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Icon(Icons.route_rounded, size: 20, color: Soft.accent),
            SizedBox(width: 8),
            Text(tr('Completa tu plan'), style: Soft.section),
          ]),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 2, 20, 12),
          child: Text(tr('Dos ofertas que combinan, a unos pasos una de otra.'),
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
        ),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: pairs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _PairCard(pair: pairs[i], onOpen: onOpen)
                .animate()
                .fadeIn(delay: (60 * i).ms, duration: 300.ms)
                .slideX(begin: 0.08, end: 0),
          ),
        ),
      ]),
    );
  }
}

class _PairCard extends StatelessWidget {
  final PlanPair pair;
  final ValueChanged<Promotion> onOpen;
  const _PairCard({required this.pair, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Soft.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 300,
        child: Column(children: [
        SizedBox(
          height: 150,
          child: Stack(children: [
            Row(children: [
              Expanded(child: _Half(deal: pair.first, onTap: () => onOpen(pair.first))),
              const SizedBox(width: 1),
              Expanded(child: _Half(deal: pair.next.deal, label: pair.next.why, onTap: () => onOpen(pair.next.deal))),
            ]),
            // The "+" between the two photos.
            Positioned(
              top: 27,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: Soft.float,
                    ),
                    child: const Icon(Icons.add_rounded, size: 18, color: Soft.ink),
                  ),
                ),
              ),
            ),
          ]),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            color: Soft.skyTile,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.centerLeft,
            child: Row(children: [
              const Icon(Icons.directions_walk_rounded, size: 18, color: Soft.accentDeep),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr('{0} entre ellos · {1}', [pair.next.distance, pair.next.walk]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontFamily: 'Jakarta', fontSize: 12.5, fontWeight: FontWeight.w600, color: Soft.accentDeep),
                ),
              ),
            ]),
          ),
        ),
      ]),
      ),
    );
  }
}

class _Half extends StatelessWidget {
  final Promotion deal;
  final String? label;
  final VoidCallback onTap;
  const _Half({required this.deal, required this.onTap, this.label});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          Photo(deal.imageUrl ?? deal.businessLogo, width: double.infinity, height: 84),
          Positioned(
            left: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: Soft.ink, borderRadius: BorderRadius.circular(8)),
              child: Text(deal.discountLabel.length > 10 ? tr('Oferta') : deal.discountLabel,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(deal.businessName ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: label != null ? Soft.accentDeep : AppTheme.textSecondary)),
            const SizedBox(height: 2),
            Text(deal.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontFamily: 'Jakarta', fontSize: 13, height: 1.25, fontWeight: FontWeight.w700, color: Soft.ink)),
          ]),
        ),
      ]),
    );
  }
}
