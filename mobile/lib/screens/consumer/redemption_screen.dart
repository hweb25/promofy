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
import '../../services/coupon_export.dart';
import '../../services/coupon_wallet.dart';
import '../../services/supabase_service.dart';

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
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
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
          title: const Text('Tu cupón'),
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
                  Text('No pudimos cargar tu cupón', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text(
                    'Revisa tu conexión e inténtalo de nuevo. Los cupones que ya abriste se guardan en "Mis cupones" y funcionan sin internet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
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
                      label: const Text('Reintentar'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/consumer/coupons'),
                    child: const Text('Ver mis cupones'),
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
          title: const Text('Tu cupón'),
          backgroundColor: Colors.white,
          foregroundColor: AppTheme.textPrimary,
        ),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
      );
    }

    if (!c.isRedeemed) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: _ActiveView(coupon: c, offline: _offline),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Usado'),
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
  const _ActiveView({required this.coupon, required this.offline});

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
        Expanded(child: Text(msg, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500))),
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
        if (err == null && mounted) _snack('Cupón guardado en tus fotos (álbum Promofy)', ok: true);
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
    final timeText = isExpired ? 'Venció' : (short ? '$mm:$ss' : expiryLabel(c));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
        child: Column(
          children: [
            Row(
              children: [
                _SquareButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => context.canPop() ? context.pop() : context.go('/consumer/coupons'),
                ),
                Expanded(
                  child: Text(
                    c.businessName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w500, color: _ink),
                  ),
                ),
                _SquareButton(
                  icon: Icons.confirmation_number_outlined,
                  onTap: () => context.go('/consumer/coupons'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              c.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 21, height: 1.25, fontWeight: FontWeight.w700, color: _ink),
            ),
            const SizedBox(height: 10),
            _SavedChip(offline: widget.offline),
            const SizedBox(height: 16),
            Text(
              timeText,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: urgent || isExpired ? AppTheme.errorColor : _ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 290,
              height: 290,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 250,
                    height: 250,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Color(0xFFDCE8FF), Color(0xFFF2F7FF), Colors.white],
                        stops: [0.0, 0.7, 1.0],
                      ),
                    ),
                  ),
                  CustomPaint(
                    size: const Size(290, 290),
                    painter: _RingPainter(progress: progress, urgent: urgent),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1A45B5).withOpacity(0.10),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Opacity(
                      opacity: isExpired ? 0.2 : 1,
                      child: QrImageView(
                        data: c.qrData,
                        version: QrVersions.auto,
                        size: 170,
                        padding: EdgeInsets.zero,
                        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: _ink),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: _ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.94, 0.94), curve: Curves.easeOut),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (c.logoUrl != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: CachedNetworkImage(
                      imageUrl: c.logoUrl!,
                      width: 28,
                      height: 28,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => const SizedBox(),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  c.discountLabel,
                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 21, fontWeight: FontWeight.w800, color: _ink),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isExpired
                  ? 'Este cupón venció. Busca la oferta de nuevo para obtener otro.'
                  : 'Muestra este código en caja antes de pagar;\nel negocio lo escanea y aplica tu descuento.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 13.5, height: 1.55, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: c.code));
                HapticFeedback.selectionClick();
                _snack('Código copiado');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(color: const Color(0xFFF2F3F5), borderRadius: BorderRadius.circular(18)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      c.code,
                      style: const TextStyle(
                          fontFamily: 'Poppins', fontSize: 18, letterSpacing: 3, fontWeight: FontWeight.w700, color: _ink),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.copy_rounded, size: 17, color: AppTheme.textSecondary),
                  ],
                ),
              ),
            ),
            if (!isExpired) ...[
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.download_rounded,
                      label: 'Guardar imagen',
                      primary: true,
                      busy: _busy == _Busy.image,
                      onTap: () => _run(_Busy.image),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.picture_as_pdf_rounded,
                      label: 'PDF',
                      busy: _busy == _Busy.pdf,
                      onTap: () => _run(_Busy.pdf),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.ios_share_rounded,
                      label: 'Compartir',
                      busy: _busy == _Busy.share,
                      onTap: () => _run(_Busy.share),
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 200.ms, duration: 350.ms).slideY(begin: 0.15, end: 0),
            ],
            const SizedBox(height: 26),
            GestureDetector(
              onTap: () => context.go(isExpired ? '/consumer' : '/consumer/coupons'),
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: _ink,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: _ink.withOpacity(0.25), blurRadius: 20, offset: const Offset(0, 10))],
                ),
                child: Icon(isExpired ? Icons.home_rounded : Icons.check_rounded, color: Colors.white, size: 28),
              ),
            ),
            const SizedBox(height: 8),
            Text(isExpired ? 'Volver a ofertas' : 'Listo · ver mis cupones',
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppTheme.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _SavedChip extends StatelessWidget {
  final bool offline;
  const _SavedChip({required this.offline});

  @override
  Widget build(BuildContext context) {
    final color = offline ? const Color(0xFFB26A00) : AppTheme.successColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(offline ? Icons.cloud_off_rounded : Icons.offline_pin_rounded, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            offline ? 'Sin conexión · cupón guardado en tu teléfono' : 'Guardado en tu teléfono · funciona sin internet',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool primary;
  final bool busy;
  final VoidCallback onTap;
  const _ActionButton({
    required this.icon,
    required this.label,
    this.primary = false,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : _ink;
    return Material(
      color: primary ? AppTheme.primaryColor : const Color(0xFFF2F3F5),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: busy ? null : onTap,
        child: SizedBox(
          height: 74,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              busy
                  ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
                  : Icon(icon, color: fg, size: 23),
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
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
  const _SquareButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF2F3F5),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(width: 48, height: 48, child: Icon(icon, color: _ink)),
      ),
    );
  }
}

/// Thin countdown ring with a dotted track and a knob at the leading edge.
class _RingPainter extends CustomPainter {
  final double progress;
  final bool urgent;
  _RingPainter({required this.progress, required this.urgent});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 8;
    final track = Paint()..color = const Color(0xFFD7DBE3);
    for (var i = 0; i < 90; i++) {
      final a = 2 * math.pi * i / 90;
      canvas.drawCircle(c + Offset(math.cos(a) * r, math.sin(a) * r), 1.1, track);
    }
    if (progress <= 0) return;
    final color = urgent ? AppTheme.errorColor : _ink;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    const start = -math.pi / 2;
    final sweep = 2 * math.pi * progress;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep, false, arc);
    final end = start + sweep;
    canvas.drawCircle(c + Offset(math.cos(start) * r, math.sin(start) * r), 4.5, Paint()..color = color);
    canvas.drawCircle(c + Offset(math.cos(end) * r, math.sin(end) * r), 7,
        Paint()..color = AppTheme.primaryColor);
    canvas.drawCircle(c + Offset(math.cos(end) * r, math.sin(end) * r), 3, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress || old.urgent != urgent;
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
                const Text(
                  '¡Canjeado!',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 400.ms)
                    .slideY(begin: 0.3, end: 0, delay: 200.ms, duration: 400.ms),
                const SizedBox(height: 8),
                Text(
                  'Disfruta tu oferta en $businessName 🎉',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ).animate().fadeIn(delay: 320.ms, duration: 400.ms),
                if (savedLabel != null) ...[
                  const SizedBox(height: 22),
                  const Text(
                    'Ahorraste',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    savedLabel!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 46,
                      fontWeight: FontWeight.w800,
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
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Flexible(
                        child: Text(
                          'desbloqueado en\n$promoTitle',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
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
                    child: const Text(
                      'Listo',
                      style: TextStyle(
                        fontFamily: 'Poppins',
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
