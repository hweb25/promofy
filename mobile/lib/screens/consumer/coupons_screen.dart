import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../services/coupon_wallet.dart';
import '../../widgets/soft_ui.dart';

/// "Mis cupones": every claimed deal, kept on the phone so it can be shown
/// at the business even without internet.
class CouponsScreen extends ConsumerStatefulWidget {
  const CouponsScreen({super.key});

  @override
  ConsumerState<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends ConsumerState<CouponsScreen> {
  bool _showUsed = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(couponWalletProvider.notifier).sync());
    // Keep "Vence en …" labels fresh.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(couponWalletProvider);
    final active = all.where((c) => c.isActive).toList();
    final past = all.where((c) => !c.isActive).toList();
    final list = _showUsed ? past : active;

    return ColoredBox(
      color: Colors.white,
      child: RefreshIndicator(
        color: Soft.brand,
        onRefresh: () => ref.read(couponWalletProvider.notifier).sync(),
        child: ListView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: EdgeInsets.fromLTRB(0, MediaQuery.of(context).padding.top + 12, 0, 32),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('Mis cupones', style: Soft.display),
            ),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Icon(Icons.offline_pin_rounded, size: 15, color: AppTheme.successColor),
                  SizedBox(width: 5),
                  Expanded(
                    child: Text('Guardados en tu teléfono · funcionan sin internet',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppTheme.textSecondary)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Tabs(
              left: 'Activos (${active.length})',
              right: 'Usados y vencidos (${past.length})',
              rightSelected: _showUsed,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() => _showUsed = v);
              },
            ),
            const SizedBox(height: 16),
            if (list.isEmpty)
              _Empty(used: _showUsed)
            else
              ...list.asMap().entries.map((e) {
                final c = e.value;
                final ticket = Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _CouponTicket(
                    coupon: c,
                    onTap: () => context.push('/consumer/redemption/${c.id}'),
                  ),
                ).animate().fadeIn(delay: (40 * e.key).ms, duration: 250.ms);
                if (c.isActive) return ticket;
                return Dismissible(
                  key: ValueKey(c.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 32),
                    child: const Icon(Icons.delete_outline_rounded, color: AppTheme.errorColor),
                  ),
                  onDismissed: (_) => ref.read(couponWalletProvider.notifier).remove(c.id),
                  child: ticket,
                );
              }),
            if (list.isNotEmpty && !_showUsed)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  'Muestra el código QR en caja; el negocio lo escanea y aplica tu descuento.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5, height: 1.5, color: AppTheme.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Two underlined tabs, full width.
class _Tabs extends StatelessWidget {
  final String left, right;
  final bool rightSelected;
  final ValueChanged<bool> onChanged;
  const _Tabs({required this.left, required this.right, required this.rightSelected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget tab(String text, bool selected, bool value) => Expanded(
          child: InkWell(
            onTap: () => onChanged(value),
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: selected ? AppTheme.primaryColor : Colors.transparent,
                    width: 2.5,
                  ),
                ),
              ),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? Soft.ink : AppTheme.textSecondary,
                ),
              ),
            ),
          ),
        );
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Soft.line))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [tab(left, !rightSelected, false), tab(right, rightSelected, true)]),
      ),
    );
  }
}

class _CouponTicket extends StatelessWidget {
  final SavedCoupon coupon;
  final VoidCallback onTap;
  const _CouponTicket({required this.coupon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    final active = c.isActive;
    final soon = active && c.remaining.inHours < 24;
    final chipColor = !active
        ? AppTheme.textSecondary
        : soon
            ? AppTheme.errorColor
            : AppTheme.primaryColor;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Opacity(
        opacity: active ? 1 : 0.6,
        child: CustomPaint(
          foregroundPainter: _TicketBorder(),
          child: ClipPath(
            clipper: _TicketClipper(cutX: 0.76),
            child: Container(
              color: Colors.white,
              height: 104,
              child: Row(
                children: [
                  // Photo with the discount on it.
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 80,
                        height: 80,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (c.imageUrl != null)
                              CachedNetworkImage(
                                imageUrl: c.imageUrl!,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Container(color: Soft.blueTile),
                              )
                            else
                              Container(color: Soft.blueTile),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.black.withOpacity(0.55)],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 8,
                              bottom: 7,
                              right: 6,
                              child: Text(
                                c.discountLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Business, deal and expiry.
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 14, 10, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            c.businessName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: Soft.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Soft.label.copyWith(fontSize: 12.5),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: chipColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              expiryLabel(c),
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: chipColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Stub with the QR icon / status.
                  CustomPaint(
                    painter: _DashPainter(),
                    child: const SizedBox(width: 2, height: 104),
                  ),
                  SizedBox(
                    width: 70,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          c.isRedeemed
                              ? Icons.verified_rounded
                              : active
                                  ? Icons.qr_code_2_rounded
                                  : Icons.timer_off_outlined,
                          size: 30,
                          color: c.isRedeemed
                              ? AppTheme.successColor
                              : active
                                  ? Soft.brand
                                  : AppTheme.textSecondary,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c.isRedeemed
                              ? 'USADO'
                              : active
                                  ? 'Mostrar'
                                  : 'VENCIDO',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: active ? 0 : 0.8,
                            color: active ? Soft.brand : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded ticket with two half-circle notches where the stub begins.
class _TicketClipper extends CustomClipper<Path> {
  final double cutX; // where the stub starts, as a fraction of the width
  _TicketClipper({required this.cutX});

  @override
  Path getClip(Size size) {
    final x = size.width - 72;
    return Path.combine(
      PathOperation.difference,
      Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16))),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(x, 0), radius: 10))
        ..addOval(Rect.fromCircle(center: Offset(x, size.height), radius: 10)),
    );
  }

  @override
  bool shouldReclip(covariant _TicketClipper old) => old.cutX != cutX;
}

/// Hairline around the ticket shape (notches included).
class _TicketBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _TicketClipper(cutX: 0.76).getClip(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Soft.line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFDDE0E6)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var y = 16.0; y < size.height - 16; y += 9) {
      canvas.drawLine(Offset(1, y), Offset(1, y + 4), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Empty extends StatelessWidget {
  final bool used;
  const _Empty({required this.used});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 0),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: Soft.blueTile, shape: BoxShape.circle),
            child: Icon(used ? Icons.history_rounded : Icons.confirmation_number_outlined,
                size: 28, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 18),
          Text(
            used ? 'Nada por aquí todavía' : 'Aún no tienes cupones',
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 17, fontWeight: FontWeight.w700, color: Soft.ink),
          ),
          const SizedBox(height: 6),
          Text(
            used
                ? 'Los cupones que uses o que venzan aparecerán aquí.'
                : 'Canjea una oferta y tu código QR se guarda aquí, listo para mostrarlo en el negocio.',
            textAlign: TextAlign.center,
            style: Soft.label.copyWith(fontSize: 13.5, height: 1.5),
          ),
          if (!used) ...[
            const SizedBox(height: 20),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => context.go('/consumer'),
                icon: const Icon(Icons.local_offer_rounded, size: 18),
                label: const Text('Ver ofertas'),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 350.ms);
  }
}
