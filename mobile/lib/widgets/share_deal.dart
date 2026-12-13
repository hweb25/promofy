import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/promotion.dart';
import 'account_actions.dart' show legalSite;
import 'soft_ui.dart';

/// Sends a deal to a friend (WhatsApp, Messenger, SMS…) with the offer, the
/// place, until when it's valid and where to get the app.
Future<void> shareDeal(BuildContext context, Promotion p) async {
  HapticFeedback.selectionClick();
  final place = p.businessName ?? 'un negocio';
  final where = [p.businessAddress, p.businessCity].whereType<String>().join(', ');
  final until = DateFormat("d 'de' MMMM", 'es').format(p.endsAt);
  final text = [
    '¡Checa esta oferta! 🔥',
    '${p.discountLabel} en $place: ${p.title}',
    if (where.isNotEmpty) '📍 $where',
    'Válida hasta el $until.',
    '',
    'Bájate Promofy y saca tu cupón gratis 👉 $legalSite',
  ].join('\n');
  final box = context.findRenderObject() as RenderBox?;
  await Share.share(
    text,
    subject: 'Oferta en $place',
    sharePositionOrigin: box != null && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null,
  );
}

/// "Mándasela a un amigo" button.
class ShareDealButton extends StatelessWidget {
  final Promotion promo;
  final bool compact;
  const ShareDealButton({super.key, required this.promo, this.compact = false});

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Builder(
        builder: (ctx) => Material(
          color: Soft.blueTile,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => shareDeal(ctx, promo),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.send_rounded, size: 15, color: Soft.accentDeep),
                  SizedBox(width: 6),
                  Text('A un amigo',
                      style: TextStyle(
                          fontFamily: 'Jakarta', fontSize: 12.5, fontWeight: FontWeight.w700, color: Soft.accentDeep)),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Builder(
      builder: (ctx) => SizedBox(
        width: double.infinity,
        height: 52,
        child: TextButton.icon(
          onPressed: () => shareDeal(ctx, promo),
          icon: const Icon(Icons.send_rounded, size: 19),
          label: const Text('Mándasela a un amigo'),
          style: TextButton.styleFrom(
            foregroundColor: Soft.accentDeep,
            backgroundColor: Soft.blueTile,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
