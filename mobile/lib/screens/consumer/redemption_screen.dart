import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../services/supabase_service.dart';

class RedemptionScreen extends ConsumerStatefulWidget {
  final String redemptionId;
  const RedemptionScreen({super.key, required this.redemptionId});

  @override
  ConsumerState<RedemptionScreen> createState() => _RedemptionScreenState();
}

class _RedemptionScreenState extends ConsumerState<RedemptionScreen> {
  Map<String, dynamic>? _redemption;
  Timer? _timer;
  Duration _timeRemaining = Duration.zero;
  bool _isRedeemed = false;
  bool _error = false;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _loadRedemption();
  }

  Future<void> _loadRedemption() async {
    try {
      final data = await SupabaseService.client
          .from('redemptions')
          .select(
              '*, promotions(title, description, discount_type, discount_value, original_price, image_url), businesses(name, logo_url)')
          .eq('id', widget.redemptionId)
          .single();

      if (!mounted) return;

      setState(() {
        _redemption = data;
        _isRedeemed = data['status'] == 'redeemed';
      });

      if (!_isRedeemed) {
        _startCountdown();
        _listenForRedemption();
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  void _startCountdown() {
    final expiresAt = DateTime.parse(_redemption!['expires_at']);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = expiresAt.difference(DateTime.now());
      if (remaining.isNegative) {
        _timer?.cancel();
        if (mounted) setState(() => _timeRemaining = Duration.zero);
      } else {
        if (mounted) setState(() => _timeRemaining = remaining);
      }
    });
    _timeRemaining = expiresAt.difference(DateTime.now());
  }

  void _listenForRedemption() {
    _sub = SupabaseService.client
        .from('redemptions')
        .stream(primaryKey: ['id'])
        .eq('id', widget.redemptionId)
        .listen((data) {
      if (data.isNotEmpty && data.first['status'] == 'redeemed' && mounted) {
        _onRedeemed();
      }
    });
  }

  void _onRedeemed() {
    if (_isRedeemed) return;
    _timer?.cancel();
    HapticFeedback.mediumImpact();
    setState(() => _isRedeemed = true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  String _discountLabel(Map<String, dynamic>? promo) {
    if (promo == null) return 'Oferta';
    final type = promo['discount_type'];
    final val = (promo['discount_value'] as num?)?.round();
    switch (type) {
      case 'percentage':
        return '-$val%';
      case 'bogo':
        return '2 × 1';
      case 'fixed':
        return '-\$$val';
      case 'free_item':
        return 'GRATIS';
      default:
        return promo['title']?.toString() ?? 'Oferta';
    }
  }

  String? _savedLabel(Map<String, dynamic>? promo) {
    if (promo == null) return null;
    final orig = (promo['original_price'] as num?)?.toDouble();
    if (orig == null) return null;
    final type = promo['discount_type'];
    final val = (promo['discount_value'] as num?)?.toDouble();
    double? saved;
    switch (type) {
      case 'percentage':
        if (val != null) saved = orig * val / 100;
        break;
      case 'fixed':
        saved = val;
        break;
      case 'free_item':
        saved = orig;
        break;
    }
    if (saved == null || saved <= 0) return null;
    return saved == saved.roundToDouble()
        ? '\$${saved.round()}'
        : '\$${saved.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: const Text('Tu oferta'),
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
                  const Icon(Icons.wifi_off_rounded,
                      size: 52, color: AppTheme.textLight),
                  const SizedBox(height: 14),
                  Text('No pudimos cargar tu código',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text(
                    'Revisa tu conexión e inténtalo de nuevo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() => _error = false);
                        _loadRedemption();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Reintentar'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/consumer'),
                    child: const Text('Volver a ofertas'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_redemption == null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: const Text('Tu oferta'),
          backgroundColor: AppTheme.surfaceColor,
          foregroundColor: AppTheme.textPrimary,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    final code = _redemption!['redemption_code']?.toString() ?? '';
    final promotion = _redemption!['promotions'] as Map<String, dynamic>?;
    final business = _redemption!['businesses'] as Map<String, dynamic>?;
    final isExpired = !_isRedeemed &&
        (_timeRemaining.isNegative || _timeRemaining == Duration.zero);
    final claimed = DateTime.tryParse(_redemption!['claimed_at']?.toString() ?? '');
    final expires = DateTime.tryParse(_redemption!['expires_at']?.toString() ?? '');
    final total = claimed != null && expires != null
        ? expires.difference(claimed)
        : const Duration(minutes: 30);

    if (!_isRedeemed) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: _ActiveView(
          qrData: _redemption!['qr_data']?.toString() ?? code,
          code: code,
          businessName: business?['name']?.toString() ?? 'Business',
          logoUrl: business?['logo_url']?.toString(),
          promoTitle: promotion?['title']?.toString() ?? 'Promoción',
          discountLabel: _discountLabel(promotion),
          timeRemaining: _timeRemaining,
          totalTime: total,
          isExpired: isExpired,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Usada'),
        backgroundColor: AppTheme.successColor,
        foregroundColor: Colors.white,
      ),
      body: _SuccessView(
        businessName: business?['name']?.toString() ?? 'the business',
        discountLabel: _discountLabel(promotion),
        promoTitle: promotion?['title']?.toString() ?? 'tu oferta',
        savedLabel: _savedLabel(promotion),
        onDone: () => context.go('/consumer'),
      ),
    );
  }
}

// ── Active state — clean QR card (Stitch style) ───────────────────────────────
class _ActiveView extends StatelessWidget {
  final String qrData;
  final String code;
  final String businessName;
  final String? logoUrl;
  final String promoTitle;
  final String discountLabel;
  final Duration timeRemaining;
  final Duration totalTime;
  final bool isExpired;

  const _ActiveView({
    required this.qrData,
    required this.code,
    required this.businessName,
    required this.logoUrl,
    required this.promoTitle,
    required this.discountLabel,
    required this.timeRemaining,
    required this.totalTime,
    required this.isExpired,
  });

  @override
  Widget build(BuildContext context) {
    final mm = timeRemaining.inMinutes.toString().padLeft(2, '0');
    final ss = (timeRemaining.inSeconds % 60).toString().padLeft(2, '0');
    final urgent = !isExpired && timeRemaining.inMinutes < 5;
    final total = totalTime.inSeconds <= 0 ? 1800 : totalTime.inSeconds;
    final progress = isExpired ? 0.0 : (timeRemaining.inSeconds / total).clamp(0.0, 1.0);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
        child: Column(
          children: [
            Row(
              children: [
                _SquareButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => context.canPop() ? context.pop() : context.go('/consumer'),
                ),
                Expanded(
                  child: Text(
                    businessName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: _ink,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: 26),
            Text(
              promoTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 21,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              isExpired ? 'Expirado' : '$mm:$ss',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: urgent || isExpired ? AppTheme.errorColor : _ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 290,
              height: 290,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Soft blue glow, like the halo behind the athlete.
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
                        data: qrData,
                        version: QrVersions.auto,
                        size: 158,
                        padding: EdgeInsets.zero,
                        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.circle, color: _ink),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.circle,
                          color: _ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.94, 0.94), curve: Curves.easeOut),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (logoUrl != null && logoUrl!.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.network(logoUrl!, width: 28, height: 28, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox()),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  discountLabel,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isExpired
                  ? 'Este código expiró. Canjea la oferta de nuevo para obtener otro.'
                  : 'Muestra este código en caja antes de pagar;\nel personal lo escanea para aplicar tu descuento.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13.5,
                height: 1.55,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: code));
                HapticFeedback.selectionClick();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Código copiado', style: TextStyle(fontFamily: 'Poppins')),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: _ink,
                ));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F3F5),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      code,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.copy_rounded, size: 17, color: AppTheme.textSecondary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            GestureDetector(
              onTap: () => context.go('/consumer'),
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: _ink,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: _ink.withOpacity(0.25), blurRadius: 20, offset: const Offset(0, 10)),
                  ],
                ),
                child: Icon(isExpired ? Icons.home_rounded : Icons.check_rounded, color: Colors.white, size: 28),
              ),
            ),
            const SizedBox(height: 8),
            Text(isExpired ? 'Volver a ofertas' : 'Listo',
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppTheme.textSecondary)),
          ],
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
