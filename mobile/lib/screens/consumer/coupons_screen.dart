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

    return Container(
      color: Colors.white,
      child: RefreshIndicator(
        color: Soft.brand,
        onRefresh: () => ref.read(couponWalletProvider.notifier).sync(),
        child: ListView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, 40),
          children: [
            Row(
              children: [
                SoftIconButton(icon: Icons.home_outlined, onTap: () => context.go('/consumer')),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.offline_pin_rounded, size: 16, color: AppTheme.successColor),
                      SizedBox(width: 6),
                      Text('Funciona sin internet',
                          style: TextStyle(
                              fontFamily: 'Jakarta',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.successColor)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            const Text('Tus', style: Soft.hello),
            const Text('cupones', style: Soft.display),
            const SizedBox(height: 8),
            Text(
              'Muestra el código QR en caja y el negocio lo escanea. También puedes guardarlo como imagen o PDF.',
              style: Soft.label.copyWith(fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 20),
            _Segmented(
              left: 'Activos (${active.length})',
              right: 'Usados y vencidos (${past.length})',
              rightSelected: _showUsed,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() => _showUsed = v);
              },
            ),
            const SizedBox(height: 18),
            if (list.isEmpty)
              _Empty(used: _showUsed)
            else
              ...list.asMap().entries.map((e) {
                final c = e.value;
                final ticket = Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _CouponTicket(
                    coupon: c,
                    onTap: () => context.push('/consumer/redemption/${c.id}'),
                  ),
                ).animate().fadeIn(delay: (60 * e.key).ms, duration: 300.ms).slideY(begin: 0.08, end: 0);
                if (c.isActive) return ticket;
                return Dismissible(
                  key: ValueKey(c.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.delete_outline_rounded, color: AppTheme.errorColor),
                  ),
                  onDismissed: (_) => ref.read(couponWalletProvider.notifier).remove(c.id),
                  child: ticket,
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  final String left, right;
  final bool rightSelected;
  final ValueChanged<bool> onChanged;
  const _Segmented({required this.left, required this.right, required this.rightSelected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget seg(String text, bool selected, bool value) => Expanded(
          child: GestureDetector(
            onTap: () => onChanged(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? Soft.brand : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppTheme.textSecondary,
                ),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [seg(left, !rightSelected, false), seg(right, rightSelected, true)]),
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
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: Soft.float,
          ),
          child: ClipPath(
            clipper: _TicketClipper(cutX: 0.76),
            child: Container(
              color: Colors.white,
              height: 118,
              child: Row(
                children: [
                  // Photo with the discount on it.
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        width: 90,
                        height: 94,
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
                                  fontFamily: 'Jakarta',
                                  fontSize: 17,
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
                              fontFamily: 'Jakarta',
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
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: chipColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              expiryLabel(c),
                              style: TextStyle(
                                fontFamily: 'Jakarta',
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
                    child: const SizedBox(width: 2, height: 118),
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
                          size: 34,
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
                            fontFamily: 'Jakarta',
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
      Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24))),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(x, 0), radius: 10))
        ..addOval(Rect.fromCircle(center: Offset(x, size.height), radius: 10)),
    );
  }

  @override
  bool shouldReclip(covariant _TicketClipper old) => old.cutX != cutX;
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
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(color: Soft.blueTile, borderRadius: BorderRadius.circular(32)),
            child: Icon(used ? Icons.history_rounded : Icons.confirmation_number_rounded,
                size: 44, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 18),
          Text(
            used ? 'Nada por aquí todavía' : 'Aún no tienes cupones',
            style: const TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700, color: Soft.ink),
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
              height: 52,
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
