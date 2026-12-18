import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../services/loyalty_service.dart';
import '../../widgets/loyalty_ui.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// "Tarjetas" in Mis cupones: the customer's QR, rewards ready to use and
/// a stamp card per business.
class LoyaltyCardsTab extends ConsumerWidget {
  const LoyaltyCardsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(myLoyaltyCardsProvider);
    final list = cards.valueOrNull ?? const <LoyaltyCard>[];
    final rewards = [for (final c in list) ...c.rewards.where((r) => r.usable)];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _MemberQrButton(onTap: () => showMemberQrSheet(context, ref)),
        if (rewards.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(rewards.length == 1 ? tr('Tienes un premio') : tr('Tienes {0} premios', [rewards.length]), style: Soft.section),
          const SizedBox(height: 10),
          for (final r in rewards)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RewardTicket(reward: r, onTap: () => showRewardSheet(context, r)),
            ),
        ],
        const SizedBox(height: 22),
        if (cards.isLoading && list.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: AppTheme.primaryColor)),
          )
        else if (list.isEmpty)
          const _NoCards()
        else ...[
          Text(tr('Tus tarjetas'), style: Soft.section),
          const SizedBox(height: 10),
          for (final e in list.asMap().entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: LoyaltyCardView(card: e.value, onTap: () => context.push('/consumer/business/${e.value.businessId}'))
                  .animate()
                  .fadeIn(delay: (60 * e.key).ms, duration: 250.ms)
                  .slideY(begin: 0.06, end: 0),
            ),
          Padding(
            padding: EdgeInsets.only(top: 2),
            child: Text(
              tr('Un sello por visita: al canjear un cupón o al enseñar tu QR en caja.'),
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, height: 1.5, color: AppTheme.textSecondary),
            ),
          ),
        ],
      ]),
    );
  }
}

class _MemberQrButton extends StatelessWidget {
  final VoidCallback onTap;
  const _MemberQrButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Soft.ink,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.qr_code_2_rounded, size: 34, color: Soft.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('Mi QR de cliente'),
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                SizedBox(height: 2),
                Text(tr('Enséñalo en caja y junta sellos'),
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: Colors.white70)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ]),
        ),
      ),
    );
  }
}

class _NoCards extends StatelessWidget {
  const _NoCards();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(color: Soft.blueTile, shape: BoxShape.circle),
          child: const Icon(Icons.loyalty_outlined, size: 28, color: Soft.accent),
        ),
        const SizedBox(height: 18),
        Text(tr('Todavía no tienes tarjetas'),
            style: TextStyle(fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: Soft.ink)),
        const SizedBox(height: 6),
        Text(
          tr('En los negocios con tarjeta de sellos te ponen un sello cada vez que canjeas un cupón o enseñas tu QR. Al llenarla, te llevas un premio.'),
          textAlign: TextAlign.center,
          style: Soft.label.copyWith(fontSize: 13.5, height: 1.5),
        ),
      ]),
    ).animate().fadeIn(duration: 350.ms);
  }
}
