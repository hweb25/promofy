import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/loyalty_service.dart';
import 'soft_ui.dart';
import 'package:promofy/config/i18n.dart';

const _ink = Color(0xFF111215);

/// One circle per stamp; the last one holds the reward.
class StampGrid extends StatelessWidget {
  final int stamps;
  final int required;
  final bool dark;
  final double gap;
  const StampGrid({super.key, required this.stamps, required this.required, this.dark = true, this.gap = 8});

  @override
  Widget build(BuildContext context) {
    final cols = required <= 5 ? required : required <= 10 ? 5 : required <= 12 ? 6 : 7;
    final filled = stamps.clamp(0, required);
    final onBg = dark ? Colors.white : _ink;
    final offLine = dark ? Colors.white.withOpacity(0.22) : const Color(0xFFDDE0E6);
    return LayoutBuilder(builder: (context, box) {
      final size = (box.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var i = 0; i < required; i++)
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? onBg : Colors.transparent,
                border: i < filled ? null : Border.all(color: i == required - 1 ? Soft.accent : offLine, width: 2),
              ),
              child: i == required - 1
                  ? Icon(Icons.card_giftcard_rounded, size: size * 0.46, color: i < filled ? (dark ? _ink : Colors.white) : Soft.accent)
                  : i < filled
                      ? Icon(Icons.check_rounded, size: size * 0.5, color: dark ? _ink : Colors.white)
                      : null,
            )
                .animate(delay: (30 * i).ms)
                .scale(begin: const Offset(0.6, 0.6), duration: 300.ms, curve: Curves.easeOutBack)
                .fadeIn(duration: 200.ms),
        ],
      );
    });
  }
}

/// The customer's stamp card for one business.
class LoyaltyCardView extends StatelessWidget {
  final LoyaltyCard card;
  final VoidCallback? onTap;
  const LoyaltyCardView({super.key, required this.card, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = card;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: Soft.brandGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: _ink.withOpacity(0.18), blurRadius: 24, offset: const Offset(0, 10))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            LogoAvatar(c.logoUrl, size: 40, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.businessName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                Text(c.active ? tr('Tarjeta de sellos') : tr('Tarjeta en pausa'),
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: Colors.white.withOpacity(0.6))),
              ]),
            ),
            Text('${c.stamps}/${c.required}',
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
          ]),
          const SizedBox(height: 18),
          StampGrid(stamps: c.stamps, required: c.required),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(14)),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: c.left == 0 ? tr('¡Llena! ') : c.left == 1 ? tr('Te falta 1 sello: ') : tr('Te faltan {0} sellos: ', [c.left]),
                  style: TextStyle(color: Colors.white.withOpacity(0.65)),
                ),
                TextSpan(text: c.rewardTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Colors.white),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A reward ready to use, as a small ticket.
class RewardTicket extends StatelessWidget {
  final LoyaltyReward reward;
  final VoidCallback onTap;
  const RewardTicket({super.key, required this.reward, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = reward;
    return Material(
      color: Soft.blueTile,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: Soft.accent, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.card_giftcard_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                Text(
                  [
                    if (r.businessName != null) r.businessName!,
                    if (r.expiresAt != null) tr('vence {0}', [DateFormat('d MMM', dateLocale).format(r.expiresAt!)]),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: Color(0xFF5B606B)),
                ),
              ]),
            ),
            const Icon(Icons.qr_code_2_rounded, color: _ink),
          ]),
        ),
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.1, end: 0);
  }
}

/// A big QR on white, with the code under it for typing.
class _QrBlock extends StatelessWidget {
  final String data;
  const _QrBlock(this.data);

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Soft.line),
        ),
        child: QrImageView(
          data: data,
          version: QrVersions.auto,
          size: 220,
          padding: EdgeInsets.zero,
          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: _ink),
          dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: _ink),
        ),
      ),
      const SizedBox(height: 14),
      GestureDetector(
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: data));
          HapticFeedback.selectionClick();
        },
        child: Text(data,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 4, color: _ink)),
      ),
    ]);
  }
}

Future<void> _sheet(BuildContext context, List<Widget> children) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Soft.line, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 18),
          ...children,
        ]),
      ),
    ),
  );
}

/// "Mi QR de cliente": the business scans it to add a stamp.
Future<void> showMemberQrSheet(BuildContext context, WidgetRef ref) async {
  final code = await ref.read(memberCodeProvider.future);
  if (!context.mounted) return;
  if (code == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('Inicia sesión y conéctate a internet para ver tu QR.'))),
    );
    return;
  }
  await _sheet(context, [
    Text(tr('Tu QR de cliente'), style: Soft.section),
    const SizedBox(height: 6),
    Text(
      tr('Enséñalo en caja y te ponen un sello en la tarjeta del negocio. Un sello por visita.'),
      textAlign: TextAlign.center,
      style: TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, height: 1.45, color: Color(0xFF5B606B)),
    ),
    const SizedBox(height: 20),
    _QrBlock(code),
    const SizedBox(height: 12),
    Text(tr('Es solo tuyo: no lo compartas.'),
        style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: Soft.muted)),
  ]);
}

/// A reward's QR: the business scans it to hand the reward over.
Future<void> showRewardSheet(BuildContext context, LoyaltyReward r) {
  return _sheet(context, [
    Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(color: Soft.accent, borderRadius: BorderRadius.circular(18)),
      child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 28),
    ),
    const SizedBox(height: 12),
    Text(r.title, textAlign: TextAlign.center, style: Soft.section),
    const SizedBox(height: 4),
    Text(
      [
        if (r.businessName != null) r.businessName!,
        if (r.expiresAt != null) tr('Vence el {0}', [DateFormat(dpat("d 'de' MMMM"), dateLocale).format(r.expiresAt!)]),
      ].join(' · '),
      textAlign: TextAlign.center,
      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Color(0xFF5B606B)),
    ),
    if (r.description != null && r.description!.trim().isNotEmpty) ...[
      const SizedBox(height: 6),
      Text(r.description!, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: Soft.muted)),
    ],
    const SizedBox(height: 20),
    _QrBlock(r.code),
    const SizedBox(height: 12),
    Text(tr('Enséñalo en caja: lo escanean y te dan tu premio.'),
        style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: Soft.muted)),
  ]);
}

/// On a business's page: its stamp card and how many stamps the customer has.
class LoyaltyBanner extends ConsumerWidget {
  final String businessId;
  const LoyaltyBanner({super.key, required this.businessId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(businessLoyaltyProvider(businessId)).valueOrNull;
    if (data == null) return const SizedBox.shrink();
    final p = data.program;
    final have = data.stamps;
    final left = p.stampsRequired - have;
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(gradient: Soft.brandGradient, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.loyalty_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Tarjeta de sellos'),
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white70)),
              const SizedBox(height: 2),
              Text(
                have == 0
                    ? tr('Junta {0} sellos y llévate: {1}', [p.stampsRequired, p.rewardTitle])
                    : left <= 0
                        ? tr('¡Tarjeta llena! Tu premio: {0}', [p.rewardTitle])
                        : (left == 1
                            ? tr('Llevas {0} de {1}. Te falta 1 para: {2}', [have, p.stampsRequired, p.rewardTitle])
                            : tr('Llevas {0} de {1}. Te faltan {2} para: {3}', [have, p.stampsRequired, left, p.rewardTitle])),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14.5, height: 1.35, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => showMemberQrSheet(context, ref),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.qr_code_2_rounded, size: 18, color: _ink),
                  SizedBox(width: 4),
                  Text('Mi QR', style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
                ]),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var i = 0; i < p.stampsRequired; i++)
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < have ? Colors.white : Colors.transparent,
                border: i < have ? null : Border.all(color: i == p.stampsRequired - 1 ? Soft.accent : Colors.white30, width: 1.6),
              ),
              child: i < have ? const Icon(Icons.check_rounded, size: 12, color: _ink) : null,
            ),
        ]),
        const SizedBox(height: 8),
        Text(tr('Un sello por visita: al canjear un cupón aquí o al enseñar tu QR.'),
            style: TextStyle(fontFamily: 'Jakarta', fontSize: 11.5, color: Colors.white.withOpacity(0.55))),
      ]),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.08, end: 0);
  }
}
