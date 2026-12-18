import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../widgets/soft_ui.dart';
import '../../widgets/person_avatar.dart';
import '../../providers/auth_provider.dart';
import '../../services/coupon_export.dart';
import '../../services/coupon_wallet.dart';
import '../../services/supabase_service.dart';
import 'package:promofy/config/i18n.dart';

class RedemptionScreen extends ConsumerStatefulWidget {
  final String redemptionId;
  const RedemptionScreen({super.key, required this.redemptionId});

  @override
  ConsumerState<RedemptionScreen> createState() => _RedemptionScreenState();
}

class _RedemptionScreenState extends ConsumerState<RedemptionScreen> {
  SavedCoupon? _coupon;
  Timer? _timer;
  bool _error = false;
  bool _offline = false;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final wallet = ref.read(couponWalletProvider.notifier);
    // 1. The copy on the phone shows instantly, even without internet.
    await wallet.ready.timeout(const Duration(seconds: 2), onTimeout: () {});
    if (!mounted) return;
    final local = wallet.byId(widget.redemptionId);
    if (local != null) setState(() => _coupon = local);

    // 2. Fresh copy from the server, saved to the phone.
    try {
      final row = await SupabaseService.client
          .from('redemptions')
          .select(couponSelect)
          .eq('id', widget.redemptionId)
          .single()
          .timeout(const Duration(seconds: 10));
      final fresh = SavedCoupon.fromRow(row);
      await wallet.upsert(fresh);
      if (!mounted) return;
      setState(() {
        _coupon = fresh;
        _offline = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (_coupon == null) {
          _error = true;
        } else {
          _offline = true;
        }
      });
    }

    final c = _coupon;
    if (c != null && !c.isRedeemed) {
      _startTicker();
      _listenForRedemption();
    }
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {});
      // Realtime normally flips the pass the moment the business scans it;
      // a light check every 4 s covers networks or projects without it.
      if (t.tick % 4 == 0) _checkRedeemed();
    });
  }

  bool _checking = false;
  Future<void> _checkRedeemed() async {
    if (_checking) return;
    _checking = true;
    try {
      final row = await SupabaseService.client
          .from('redemptions')
          .select('status')
          .eq('id', widget.redemptionId)
          .maybeSingle()
          .timeout(const Duration(seconds: 6));
      if (row != null && row['status'] == 'redeemed' && mounted) _onRedeemed();
    } catch (_) {
    } finally {
      _checking = false;
    }
  }

  void _listenForRedemption() {
    _sub?.cancel();
    try {
      _sub = SupabaseService.client
          .from('redemptions')
          .stream(primaryKey: ['id'])
          .eq('id', widget.redemptionId)
          .listen((data) {
        if (data.isNotEmpty && data.first['status'] == 'redeemed' && mounted) {
          _onRedeemed();
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  void _onRedeemed() {
    final c = _coupon;
    if (c == null || c.isRedeemed) return;
    _timer?.cancel();
    HapticFeedback.mediumImpact();
    ref.read(couponWalletProvider.notifier).markRedeemed(c.id);
    setState(() => _coupon = c.copyWith(status: 'redeemed', redeemedAt: DateTime.now()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: Text(tr('Tu cupón')),
          backgroundColor: AppTheme.surfaceColor,
          foregroundColor: AppTheme.textPrimary,
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off_rounded, size: 52, color: AppTheme.textLight),
                  const SizedBox(height: 14),
                  Text(tr('No pudimos cargar tu cupón'), style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    tr('Checa tu conexión y vuelve a intentar. Los cupones que ya abriste se quedan en "Mis cupones" y jalan sin internet.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() => _error = false);
                        _load();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(tr('Reintentar')),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/consumer/coupons'),
                    child: Text(tr('Ver mis cupones')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final c = _coupon;
    if (c == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(tr('Tu cupón')),
          backgroundColor: Colors.white,
          foregroundColor: AppTheme.textPrimary,
        ),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
      );
    }

    if (!c.isRedeemed) {
      // Whose coupon it is: the same short name and photo the business sees
      // when it validates the code. Works offline from the saved session.
      final user = ref.watch(currentUserProvider);
      final profile = ref.watch(profileProvider).valueOrNull;
      final meta = user?.userMetadata ?? const <String, dynamic>{};
      String? pick(List<dynamic> v, {bool url = false}) => v
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty && (!url || s.startsWith('https://')))
          .firstOrNull;
      final holder = shortDisplayName(pick([profile?['full_name'], meta['full_name'], meta['name']]));
      final photo = pick([profile?['avatar_url'], meta['avatar_url'], meta['picture']], url: true);
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: _ActiveView(coupon: c, offline: _offline, holderName: holder, holderPhoto: photo),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(tr('Usado')),
        backgroundColor: AppTheme.successColor,
        foregroundColor: Colors.white,
      ),
      body: _SuccessView(
        businessName: c.businessName,
        discountLabel: c.discountLabel,
        promoTitle: c.title,
        savedLabel: c.savedLabel,
        onDone: () => context.go('/consumer/coupons'),
      ),
    );
  }
}

// ── Active coupon: QR to scan + save as image / PDF ──────────────────────────
class _ActiveView extends StatefulWidget {
  final SavedCoupon coupon;
  final bool offline;
  final String? holderName;
  final String? holderPhoto;
  const _ActiveView({required this.coupon, required this.offline, this.holderName, this.holderPhoto});

  @override
  State<_ActiveView> createState() => _ActiveViewState();
}

enum _Busy { none, image, pdf, share }

class _ActiveViewState extends State<_ActiveView> {
  _Busy _busy = _Busy.none;

  void _snack(String msg, {bool ok = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.info_outline_rounded, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500))),
      ]),
      behavior: SnackBarBehavior.floating,
      backgroundColor: ok ? AppTheme.successColor : _ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ));
  }

  Rect? _origin() {
    final box = context.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _run(_Busy what) async {
    if (_busy != _Busy.none) return;
    HapticFeedback.selectionClick();
    setState(() => _busy = what);
    String? err;
    switch (what) {
      case _Busy.image:
        err = await CouponExport.saveToGallery(widget.coupon);
        if (err == null && mounted) _snack(tr('¡Listo! Cupón guardado en tus fotos (álbum Promofy)'), ok: true);
        break;
      case _Busy.pdf:
        err = await CouponExport.sharePdf(widget.coupon, origin: _origin());
        break;
      case _Busy.share:
        err = await CouponExport.shareImage(widget.coupon, origin: _origin());
        break;
      case _Busy.none:
        break;
    }
    if (!mounted) return;
    setState(() => _busy = _Busy.none);
    if (err != null) _snack(err);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.coupon;
    final remaining = c.remaining;
    final isExpired = c.isExpired;
    final short = remaining.inHours < 1;
    final mm = remaining.inMinutes.clamp(0, 59).toString().padLeft(2, '0');
    final ss = (remaining.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');
    final urgent = !isExpired && remaining.inMinutes < 5;
    final total = c.expiresAt.difference(c.claimedAt).inSeconds;
    final progress = isExpired ? 0.0 : (remaining.inSeconds / (total <= 0 ? 1800 : total)).clamp(0.0, 1.0);
    final timeText = isExpired ? tr('Venció') : (short ? tr('Vence en {0}:{1}', [mm, ss]) : expiryLabel(c));
    final timeColor = urgent || isExpired ? AppTheme.errorColor : AppTheme.textSecondary;
    final code = c.code.length == 8 ? '${c.code.substring(0, 4)} ${c.code.substring(4)}' : c.code;

    return SafeArea(
      child: Column(
        children: [
          // ── Top bar ────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                _SquareButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: tr('Atrás'),
                  onTap: () => context.canPop() ? context.pop() : context.go('/consumer/coupons'),
                ),
                Expanded(
                  child: Text(
                    tr('Tu cupón'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w600, color: _ink),
                  ),
                ),
                _SquareButton(
                  icon: Icons.confirmation_number_outlined,
                  tooltip: tr('Mis cupones'),
                  onTap: () => context.go('/consumer/coupons'),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                children: [
                  // ── The pass ───────────────────────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [
                        BoxShadow(color: Color(0x0F111215), blurRadius: 2, offset: Offset(0, 1)),
                        BoxShadow(color: Color(0x14111215), blurRadius: 32, offset: Offset(0, 16)),
                      ],
                    ),
                    child: Column(
                      children: [
                        _PassHeader(coupon: c, expired: isExpired),
                        const _Perforation(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 4, 24, 22),
                          child: Column(
                            children: [
                              Opacity(
                                opacity: isExpired ? 0.15 : 1,
                                child: Semantics(
                                  label: tr('Código QR del cupón'),
                                  child: QrImageView(
                                    data: c.qrData,
                                    version: QrVersions.auto,
                                    size: 216,
                                    padding: EdgeInsets.zero,
                                    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: _ink),
                                    dataModuleStyle: const QrDataModuleStyle(
                                      dataModuleShape: QrDataModuleShape.square,
                                      color: _ink,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: c.code));
                                  HapticFeedback.selectionClick();
                                  _snack(tr('¡Código copiado!'), ok: true);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        code,
                                        style: const TextStyle(
                                          fontFamily: 'Jakarta',
                                          fontSize: 17,
                                          letterSpacing: 2.5,
                                          fontWeight: FontWeight.w600,
                                          color: _ink,
                                          fontFeatures: [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.content_copy_rounded, size: 15, color: AppTheme.textLight),
                                    ],
                                  ),
                                ),
                              ),
                              if (widget.holderName != null) ...[
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                                  decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(40)),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    PersonAvatar(name: widget.holderName, url: widget.holderPhoto, size: 28),
                                    const SizedBox(width: 8),
                                    Text(tr('A nombre de '),
                                        style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
                                    Text(widget.holderName!,
                                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
                                  ]),
                                ),
                              ],
                              const SizedBox(height: 18),
                              // Countdown: label + slim bar
                              Row(
                                children: [
                                  Icon(isExpired ? Icons.timer_off_outlined : Icons.schedule_rounded, size: 16, color: timeColor),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      timeText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Jakarta',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: urgent || isExpired ? AppTheme.errorColor : _ink,
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _SavedStatus(offline: widget.offline),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 5,
                                  backgroundColor: const Color(0xFFECEEF2),
                                  valueColor: AlwaysStoppedAnimation(urgent ? AppTheme.errorColor : Soft.accent),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
                  const SizedBox(height: 18),
                  // ── How to use ─────────────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(isExpired ? Icons.info_outline_rounded : Icons.qr_code_scanner_rounded,
                          size: 18, color: AppTheme.textSecondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isExpired
                              ? tr('Este cupón ya venció. Busca la oferta otra vez para sacar otro.')
                              : tr('Enseña este código en caja antes de pagar. El negocio lo escanea y te aplica el descuento.'),
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, height: 1.5, color: AppTheme.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // ── Actions: one primary, two secondary ────────────────
                  if (!isExpired) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: _busy == _Busy.none ? () => _run(_Busy.image) : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ink,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: _ink.withOpacity(0.85),
                          disabledForegroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        icon: _busy == _Busy.image
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.download_rounded, size: 20),
                        label: Text(tr('Guardar en fotos')),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.picture_as_pdf_outlined,
                            label: 'PDF',
                            busy: _busy == _Busy.pdf,
                            onTap: () => _run(_Busy.pdf),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.ios_share_rounded,
                            label: tr('Compartir'),
                            busy: _busy == _Busy.share,
                            onTap: () => _run(_Busy.share),
                          ),
                        ),
                      ],
                    ),
                  ] else
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () => context.go('/consumer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ink,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(tr('Ver ofertas'), style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600)),
                      ),
                    ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => context.go('/consumer/coupons'),
                    child: Text(tr('Ver mis cupones'),
                        style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, color: Soft.ink)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Brand-blue top of the pass: business, offer and discount.
class _PassHeader extends StatelessWidget {
  final SavedCoupon coupon;
  final bool expired;
  const _PassHeader({required this.coupon, required this.expired});

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      decoration: BoxDecoration(
        gradient: expired
            ? const LinearGradient(colors: [Color(0xFF8A8F9C), Color(0xFF6B7080)])
            : Soft.brandGradient,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: c.logoUrl != null
                    ? CachedNetworkImage(
                        imageUrl: c.logoUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const Icon(Icons.storefront_rounded, size: 18, color: AppTheme.primaryColor),
                      )
                    : const Icon(Icons.storefront_rounded, size: 18, color: AppTheme.primaryColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  c.businessName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: expired ? Colors.white : Soft.accent, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  c.discountLabel,
                  style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: expired ? AppTheme.textSecondary : Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            c.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Jakarta',
              fontSize: 22,
              height: 1.2,
              letterSpacing: -0.3,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ticket tear line: two notches cut into the card's edges and a dashed rule.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: CustomPaint(size: const Size(double.infinity, 1), painter: _DashPainter()),
          ),
          const Positioned(left: -12, child: _Notch()),
          const Positioned(right: -12, child: _Notch()),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch();

  @override
  Widget build(BuildContext context) => Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(color: AppTheme.backgroundColor, shape: BoxShape.circle),
      );
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDDE0E6)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    const dash = 6.0, gap = 6.0;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + dash, size.width), 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

/// Quiet "saved on this phone" status inside the pass.
class _SavedStatus extends StatelessWidget {
  final bool offline;
  const _SavedStatus({required this.offline});

  @override
  Widget build(BuildContext context) {
    final color = offline ? const Color(0xFFB26A00) : AppTheme.successColor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(offline ? Icons.cloud_off_rounded : Icons.offline_pin_rounded, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          offline ? tr('Sin conexión') : tr('Guardado'),
          style: TextStyle(fontFamily: 'Jakarta', fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool busy;
  final VoidCallback onTap;
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const fg = _ink;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E5EA)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: busy ? null : onTap,
        child: SizedBox(
          height: 50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              busy
                  ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
                  : Icon(icon, color: fg, size: 19),
              const SizedBox(width: 8),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: fg)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _ink = Color(0xFF111215);

class _SquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  const _SquareButton({required this.icon, required this.onTap, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(width: 44, height: 44, child: Icon(icon, color: _ink, size: 22)),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

// ── Success state — confetti peak + "You saved $X" ────────────────────────────
class _SuccessView extends StatelessWidget {
  final String businessName;
  final String discountLabel;
  final String promoTitle;
  final String? savedLabel;
  final VoidCallback onDone;

  const _SuccessView({
    required this.businessName,
    required this.discountLabel,
    required this.promoTitle,
    this.savedLabel,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: _Confetti()),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppTheme.secondaryColor, AppTheme.successColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.successColor.withOpacity(0.45),
                        blurRadius: 40,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: 72, color: Colors.white),
                )
                    .animate()
                    .scale(
                      begin: const Offset(0.2, 0.2),
                      end: const Offset(1, 1),
                      duration: 600.ms,
                      curve: Curves.elasticOut,
                    )
                    .fadeIn(duration: 250.ms),
                const SizedBox(height: 28),
                Text(
                  tr('¡Ya quedó! Promo aplicada'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 28,
                    letterSpacing: -0.8,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 400.ms)
                    .slideY(begin: 0.3, end: 0, delay: 200.ms, duration: 400.ms),
                const SizedBox(height: 8),
                Text(
                  tr('¡Que la disfrutes en {0}!', [businessName]),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 15,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ).animate().fadeIn(delay: 320.ms, duration: 400.ms),
                if (savedLabel != null) ...[
                  const SizedBox(height: 22),
                  Text(
                    tr('Ahorraste'),
                    style: TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    savedLabel!,
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 46,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.successColor,
                    ),
                  )
                      .animate()
                      .scale(
                        begin: const Offset(0.6, 0.6),
                        end: const Offset(1, 1),
                        delay: 380.ms,
                        duration: 500.ms,
                        curve: Curves.elasticOut,
                      )
                      .fadeIn(delay: 380.ms, duration: 300.ms),
                ],
                const SizedBox(height: 28),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: AppTheme.softShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: AppTheme.accentGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          discountLabel,
                          style: const TextStyle(
                            fontFamily: 'Jakarta',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Flexible(
                        child: Text(
                          tr('desbloqueado en\n{0}', [promoTitle]),
                          style: const TextStyle(
                            fontFamily: 'Jakarta',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 450.ms, duration: 450.ms)
                    .slideY(begin: 0.3, end: 0, delay: 450.ms, duration: 450.ms),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: onDone,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successColor,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(
                      tr('Listo'),
                      style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 650.ms, duration: 400.ms),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Confetti (dependency-free, plays once) ────────────────────────────────────
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiPiece> _pieces;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    const colors = [
      AppTheme.primaryColor,
      AppTheme.accentColor,
      AppTheme.secondaryColor,
      AppTheme.warningColor,
      AppTheme.violetAccent,
    ];
    _pieces = List.generate(80, (i) {
      return _ConfettiPiece(
        x: rnd.nextDouble(),
        startDelay: rnd.nextDouble() * 0.35,
        speed: 0.7 + rnd.nextDouble() * 0.6,
        drift: (rnd.nextDouble() - 0.5) * 0.4,
        size: 6 + rnd.nextDouble() * 8,
        color: colors[rnd.nextInt(colors.length)],
        rotation: rnd.nextDouble() * math.pi * 2,
        spin: (rnd.nextDouble() - 0.5) * 8,
      );
    });
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_pieces, _controller.value),
        ),
      ),
    );
  }
}

class _ConfettiPiece {
  final double x, startDelay, speed, drift, size, rotation, spin;
  final Color color;
  const _ConfettiPiece({
    required this.x,
    required this.startDelay,
    required this.speed,
    required this.drift,
    required this.size,
    required this.color,
    required this.rotation,
    required this.spin,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiPiece> pieces;
  final double progress;
  _ConfettiPainter(this.pieces, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in pieces) {
      final t = ((progress - p.startDelay) / (1 - p.startDelay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final dy = (t * p.speed) * (size.height + 60) - 40;
      final dx = size.width * p.x + math.sin(t * math.pi * 3) * p.drift * 80;
      final opacity = (1 - t).clamp(0.0, 1.0);
      paint.color = p.color.withOpacity(opacity);

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p.rotation + p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
