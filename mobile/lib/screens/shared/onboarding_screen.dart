import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import '../../widgets/promofy_logo.dart';

/// First-run welcome: three bright slides (white background, dark bold text,
/// big food photos) — then sign in. Interests and city are asked after sign-in
/// in the setup screen.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

const _ink = AppTheme.textPrimary;
const _grey = AppTheme.textSecondary;
const _blue = AppTheme.primaryColor;

String _photo(String id, [int w = 600]) =>
    'https://images.unsplash.com/photo-$id?auto=format&fit=crop&q=80&w=$w';

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  bool _busy = false;

  static const _count = 3;

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_onboarded', true);
    if (mounted) context.go('/auth/login');
  }

  void _next() {
    _pages.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  Future<void> _primary() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_page == 0) {
        _next();
      } else if (_page == 1) {
        await Permission.location.request();
        _next();
      } else {
        await Permission.notification.request();
        await _finish();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Empezar', 'Activar ubicación', 'Activar notificaciones'];
    const icons = [Icons.arrow_forward_rounded, Icons.near_me_rounded, Icons.notifications_active_rounded];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Brand + skip
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
              child: Row(
                children: [
                  const PromofyWordmark(),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    style: TextButton.styleFrom(
                      backgroundColor: AppTheme.inputFill,
                      foregroundColor: _ink,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    child: const Text('Omitir',
                        style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ],
              ),
            ),

            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: const [
                  _Slide(
                    hero: _PhotoCollage(),
                    title: 'Las mejores ofertas, ',
                    highlight: 'cerca de ti',
                    text: 'Restaurantes, cafés, bares y tiendas de tu ciudad con descuentos que solo encuentras en Promofy.',
                  ),
                  _Slide(
                    hero: _MapHero(),
                    title: 'Te avisamos ',
                    highlight: 'al pasar',
                    text: 'Activa tu ubicación y recibe la oferta justo cuando estás cerca. Nada de spam: máximo un par al día.',
                  ),
                  _Slide(
                    hero: _TicketHero(),
                    title: 'Canjea con ',
                    highlight: 'un toque',
                    text: 'Muestra tu código QR en caja y listo. Activa las notificaciones para no perderte ninguna oferta.',
                  ),
                ],
              ),
            ),

            // Dots + CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_count, (i) {
                      final on = i == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: on ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: on ? _blue : AppTheme.dividerColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: _primary,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Row(
                          key: ValueKey(_page),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(labels[_page],
                                style: const TextStyle(
                                    fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700)),
                            const SizedBox(width: 10),
                            Icon(icons[_page], size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 44,
                    child: _page == 2
                        ? null
                        : TextButton(
                            onPressed: _page == 0 ? _finish : _next,
                            child: Text(
                              _page == 0 ? 'Ya tengo cuenta · Iniciar sesión' : 'Ahora no',
                              style: const TextStyle(
                                  fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: _grey),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Blue symbol + "Promo" (blue) "fy" (ink) — for white backgrounds.
class PromofyWordmark extends StatelessWidget {
  final double size;
  const PromofyWordmark({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/images/promofy_symbol_blue.png', width: size * 1.35, height: size * 1.35),
        const SizedBox(width: 6),
        Text.rich(
          TextSpan(children: [
            const TextSpan(text: 'Promo', style: TextStyle(color: _blue)),
            const TextSpan(text: 'fy', style: TextStyle(color: _ink)),
          ]),
          style: TextStyle(fontFamily: 'Jakarta', fontSize: size, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        ),
      ],
    );
  }
}

class _Slide extends StatelessWidget {
  final Widget hero;
  final String title;
  final String highlight;
  final String text;
  const _Slide({required this.hero, required this.title, required this.highlight, required this.text});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                SizedBox(height: (c.maxHeight * 0.56).clamp(260.0, 420.0), child: hero),
                const SizedBox(height: 26),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: title),
                    TextSpan(text: highlight, style: const TextStyle(color: _blue)),
                  ]),
                  style: const TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 30,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    color: _ink,
                  ),
                ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.15, end: 0, curve: Curves.easeOut),
                const SizedBox(height: 10),
                Text(
                  text,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, height: 1.5, color: _grey),
                ).animate().fadeIn(delay: 120.ms, duration: 350.ms),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );
    });
  }
}

// ─── Heroes ──────────────────────────────────────────────────────────────────

class _Photo extends StatelessWidget {
  final String id;
  final double radius;
  const _Photo(this.id, {this.radius = 26});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedNetworkImage(
        imageUrl: _photo(id),
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(color: const Color(0xFFD6F5E6)),
        errorWidget: (_, __, ___) => Container(color: const Color(0xFFD6F5E6)),
      ),
    );
  }
}

class _Sticker extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final double angle;
  const _Sticker(this.label, {this.bg = _blue, this.fg = Colors.white, this.angle = -0.08});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(40),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Text(label,
            style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: fg)),
      ),
    );
  }
}

/// Slide 1: staggered grid of food photos with deal stickers.
class _PhotoCollage extends StatelessWidget {
  const _PhotoCollage();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
                children: [
                  const Expanded(flex: 6, child: _Photo('1565299624946-b28f40a0ae38')),
                  const SizedBox(height: 12),
                  Expanded(flex: 4, child: _Photo('1495474472287-4d71bcdd2085')),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  const SizedBox(height: 28),
                  Expanded(flex: 4, child: _Photo('1514933651103-005eec06c04b')),
                  const SizedBox(height: 12),
                  Expanded(flex: 6, child: _Photo('1504674900247-0877df9cc836')),
                ],
              ),
            ),
          ],
        ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.96, 0.96), end: const Offset(1, 1)),
        const Positioned(left: -4, top: 18, child: _Sticker('-30%')),
        const Positioned(right: -2, top: 0, child: _Sticker('2×1', bg: _ink, angle: 0.08)),
        Positioned(
          left: 0,
          right: 0,
          bottom: -6,
          child: Center(
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(40),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PromofyLogo(size: 30),
                  const SizedBox(width: 10),
                  const Text('+120 negocios en tu ciudad',
                      style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w700, fontSize: 13, color: _ink)),
                ],
              ),
            ),
          ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.4, end: 0, curve: Curves.easeOutBack),
        ),
      ],
    );
  }
}

/// Slide 2: a soft "map" with radar rings and a notification card.
class _MapHero extends StatelessWidget {
  const _MapHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEEF9F3),
        borderRadius: BorderRadius.circular(32),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _StreetsPainter())),
          // Radar
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final s in [220.0, 150.0, 84.0])
                  Container(
                    width: s,
                    height: s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _blue.withOpacity(0.08),
                      border: Border.all(color: _blue.withOpacity(0.25)),
                    ),
                  ),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: _blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [BoxShadow(color: _blue.withOpacity(0.5), blurRadius: 16)],
                  ),
                ),
              ],
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                begin: const Offset(0.96, 0.96), end: const Offset(1.04, 1.04), duration: 1400.ms),
          ),
          const Positioned(left: 30, top: 54, child: _Pin('1495474472287-4d71bcdd2085')),
          const Positioned(right: 40, top: 96, child: _Pin('1565299624946-b28f40a0ae38')),
          const Positioned(left: 70, bottom: 100, child: _Pin('1514933651103-005eec06c04b')),
          // Notification
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 22, offset: const Offset(0, 8))],
              ),
              child: Row(
                children: [
                  const PromofyLogo(size: 38),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('-30% en Pizzería Roma',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w700, fontSize: 14, color: _ink)),
                        Text('Nueva oferta a 120 m de ti',
                            style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: _grey)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const SizedBox(width: 44, height: 44, child: _Photo('1565299624946-b28f40a0ae38', radius: 12)),
                ],
              ),
            ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.5, end: 0, curve: Curves.easeOutBack),
          ),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  final String id;
  const _Pin(this.id);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: _Photo(id, radius: 30),
    );
  }
}

class _StreetsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    final thin = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..strokeWidth = 6;
    canvas.drawLine(Offset(0, size.height * 0.3), Offset(size.width, size.height * 0.22), road);
    canvas.drawLine(Offset(size.width * 0.62, 0), Offset(size.width * 0.5, size.height), road);
    canvas.drawLine(Offset(0, size.height * 0.72), Offset(size.width, size.height * 0.62), thin);
    canvas.drawLine(Offset(size.width * 0.2, 0), Offset(size.width * 0.28, size.height), thin);
    canvas.drawLine(Offset(size.width * 0.86, 0), Offset(size.width * 0.92, size.height), thin);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Slide 3: a deal ticket with a QR code.
class _TicketHero extends StatelessWidget {
  const _TicketHero();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: 0.78,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [BoxShadow(color: _blue.withOpacity(0.18), blurRadius: 40, offset: const Offset(0, 16))],
            border: Border.all(color: AppTheme.dividerColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Expanded(
                flex: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const _Photo('1495474472287-4d71bcdd2085', radius: 0),
                    const Positioned(left: 14, top: 14, child: _Sticker('-25%', angle: 0)),
                    Positioned(
                      left: 14,
                      bottom: 12,
                      child: Text('Café Aurora',
                          style: TextStyle(
                            fontFamily: 'Jakarta',
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: Colors.white,
                            shadows: [Shadow(color: Colors.black.withOpacity(0.5), blurRadius: 12)],
                          )),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Tu código',
                                style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: _grey)),
                            const Text('PRM-4821',
                                style: TextStyle(
                                    fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: _ink)),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F8EF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('Válido hoy',
                                  style: TextStyle(
                                      fontFamily: 'Jakarta',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.successColor)),
                            ),
                          ],
                        ),
                      ),
                      QrImageView(
                        data: 'PROMOFY-PRM-4821',
                        size: 110,
                        padding: EdgeInsets.zero,
                        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.circle, color: _ink),
                        dataModuleStyle:
                            const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle, color: _ink),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0).rotate(begin: -0.02, end: 0),
    );
  }
}
