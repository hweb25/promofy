import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/promotion.dart';
import '../services/coupon_export.dart';
import 'account_actions.dart' show legalSite;
import 'soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// The message sent with a deal: the offer, the place, until when it's valid
/// and where to get the app.
String dealShareText(Promotion p) {
  final place = p.businessName ?? tr('un negocio');
  final where = [p.businessAddress, p.businessCity].whereType<String>().join(', ');
  final until = DateFormat(dpat("d 'de' MMMM"), dateLocale).format(p.endsAt);
  return [
    tr('¡Checa esta oferta! 🔥'),
    tr('{0} en {1}: {2}', [p.discountLabel, place, p.title]),
    if (where.isNotEmpty) '📍 $where',
    tr('Válida hasta el {0}.', [until]),
    '',
    tr('Bájate Promofy y saca tu cupón gratis 👉 {0}', [legalSite]),
  ].join('\n');
}

/// Opens the share menu for a deal: WhatsApp and Instagram first, then a text
/// message, copy, and the phone's own share menu for everything else.
Future<void> shareDeal(BuildContext context, Promotion p) async {
  HapticFeedback.selectionClick();
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => _ShareSheet(promo: p),
  );
}

/// Share button for a deal: the share symbol, with "Compartir" next to it in
/// the full-width version.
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
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => shareDeal(ctx, promo),
            child: Tooltip(
              message: tr('Compartir'),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.adaptive.share, size: 20, color: Soft.accentDeep),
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
          icon: Icon(Icons.adaptive.share, size: 19),
          label: Text(tr('Compartir')),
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

class _ShareSheet extends StatefulWidget {
  final Promotion promo;
  const _ShareSheet({required this.promo});

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  bool _makingStory = false;

  Promotion get _p => widget.promo;
  String get _text => dealShareText(_p);

  Rect? _origin() {
    final box = context.findRenderObject() as RenderBox?;
    return box != null && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
  }

  void _toast(String msg) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Jakarta')),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _systemShare() async {
    final origin = _origin();
    Navigator.of(context).pop();
    await Share.share(_text, subject: tr('Oferta en {0}', [_p.businessName ?? 'Promofy']), sharePositionOrigin: origin);
  }

  Future<void> _whatsapp() async {
    final text = Uri.encodeComponent(_text);
    // The app directly when it's installed, otherwise WhatsApp's own link.
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse('whatsapp://send?text=$text'), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok) {
      try {
        ok = await launchUrl(Uri.parse('https://wa.me/?text=$text'), mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      await _systemShare();
    }
  }

  /// Instagram takes pictures, not text: make a story-sized picture of the
  /// deal and open the share menu on it (Instagram: Historias, Chats or
  /// Feed). The message is copied too, to paste as the caption.
  Future<void> _instagram() async {
    if (_makingStory) return;
    setState(() => _makingStory = true);
    final origin = _origin();
    try {
      final png = await CouponExport.renderDealStory(_p);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/promofy_oferta_${_p.id}.png');
      await file.writeAsBytes(png, flush: true);
      await Clipboard.setData(ClipboardData(text: _text));
      if (!mounted) return;
      Navigator.of(context).pop();
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: _text,
        sharePositionOrigin: origin,
      );
    } catch (e) {
      debugPrint('Instagram share: $e');
      if (mounted) {
        setState(() => _makingStory = false);
        _toast(tr('No pudimos preparar la imagen. Vuelve a intentarlo.'));
      }
    }
  }

  Future<void> _sms() async {
    final body = Uri.encodeComponent(_text);
    final uri = Uri.parse(!kIsWeb && Platform.isIOS ? 'sms:&body=$body' : 'sms:?body=$body');
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      await _systemShare();
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _text));
    if (!mounted) return;
    Navigator.of(context).pop();
    _toast(tr('Listo, copiado. Pégalo donde quieras.'));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Soft.line, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Text(tr('Compartir'),
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: Soft.ink)),
          const SizedBox(height: 4),
          Text(tr('{0} en {1}: {2}', [_p.discountLabel, _p.businessName ?? 'Promofy', _p.title]),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, height: 1.4, color: Soft.muted)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Target(
                label: 'WhatsApp',
                color: Soft.grey,
                icon: SvgPicture.asset('assets/icons/whatsapp.svg', width: 34, height: 34),
                onTap: _whatsapp,
              ),
              _Target(
                label: 'Instagram',
                color: Soft.grey,
                icon: _makingStory
                    ? const SizedBox(
                        width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Soft.ink))
                    : SvgPicture.asset('assets/icons/instagram.svg', width: 34, height: 34),
                onTap: _instagram,
              ),
              _Target(
                label: tr('Mensaje'),
                color: Soft.grey,
                icon: const Icon(Icons.sms_rounded, color: Soft.ink, size: 24),
                onTap: _sms,
              ),
              _Target(
                label: tr('Copiar'),
                color: Soft.grey,
                icon: const Icon(Icons.copy_rounded, color: Soft.ink, size: 22),
                onTap: _copy,
              ),
              _Target(
                label: tr('Más'),
                color: Soft.grey,
                icon: const Icon(Icons.more_horiz_rounded, color: Soft.ink, size: 26),
                onTap: _systemShare,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One app in the share menu: a round tile with its logo and name.
/// (WhatsApp and Instagram logos: assets/icons, from the MIT-licensed
/// icons_plus package.)
class _Target extends StatelessWidget {
  final String label;
  final Widget icon;
  final Color color;
  final VoidCallback onTap;
  const _Target({required this.label, required this.icon, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: icon,
            ),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: Soft.ink)),
          ],
        ),
      ),
    );
  }
}
