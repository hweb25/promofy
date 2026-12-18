import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:video_player/video_player.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/welcome_gate.dart';
import '../../widgets/promofy_logo.dart';
import 'package:promofy/config/i18n.dart';

/// Shown once after each sign-in: what Promofy does for you, one benefit at a
/// time, over real food footage (tacos, fine dining, happy diners). Stories-style: each
/// benefit plays for a few seconds; tap the right of the video for the next,
/// the left for the previous, hold to pause.
///
/// The video (assets/video/intro.mp4) is six 5-second clips, one per benefit,
/// with a keyframe at each 5 s mark so jumping between benefits is instant.
/// Clips, in order: meat tacos, tacos with salsa, friends toasting over a
/// shared meal, a chef plating a dish, a lobster plate, a friend laughing at
/// a café. Mixkit, free licence (mixkit.co/license/#videoFree), clips 38773,
/// 22895, 45727, 13261, 16536 and 43248, cropped to 3:4.
class WelcomeScreen extends ConsumerStatefulWidget {
  /// Where to go afterwards (the page the person was heading to).
  final String? to;
  const WelcomeScreen({super.key, this.to});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

const _ink = AppTheme.textPrimary;
const _grey = AppTheme.textSecondary;
const _blue = AppTheme.accentColor;
const _segment = Duration(seconds: 5);

class _Benefit {
  final String eyebrow;
  final String title;
  final String highlight;
  final String text;
  final Widget chip;
  const _Benefit(this.eyebrow, this.title, this.highlight, this.text, this.chip);
}

final _customer = [
  _Benefit(tr('Cerca de ti'), tr('Las ofertas más chidas, '), tr('cerquita de ti'),
      tr('Taquerías, cafés, bares y panaderías de tu colonia, con descuentos que solo encuentras en Promofy.'), _DealChip()),
  _Benefit(tr('Avisos al pasar'), tr('Te avisamos '), tr('al pasar'),
      tr('Si pasas cerca de una oferta, te cae un aviso. Máximo dos al día: cero spam.'), _NoticeChip()),
  _Benefit(tr('Canje en caja'), tr('Canjea con '), tr('un toque'),
      tr('Enseña tu QR en caja, el negocio lo escanea y ¡listo!, ya tienes tu descuento.'), _QrChip()),
  _Benefit(tr('Tu cartera'), tr('Tus cupones, '), tr('siempre contigo'),
      tr('Se quedan en tu cartera: jalan sin internet y los puedes bajar como imagen o PDF.'), _WalletChip()),
  _Benefit(tr('A tu gusto'), tr('Solo lo que '), tr('te gusta'),
      tr('Escoge tu ciudad y lo que se te antoja, y explora todo en el mapa en vivo.'), _InterestsChip()),
  _Benefit(tr('Gratis'), tr('Gratis y '), tr('sin letra chiquita'),
      tr('Promofy no te cobra ni un peso. Tu ubicación solo la usamos para enseñarte y avisarte de ofertas cerca.'),
      _FreeChip()),
];

final _business = [
  _Benefit(tr('Clientes nuevos'), tr('Clientes nuevos, '), tr('a la vuelta'),
      tr('Tu oferta aparece en el mapa y en la app de quien está cerca de tu negocio.'), _MapChip()),
  _Benefit(tr('Avisos al pasar'), tr('Avisamos a quien '), tr('pasa por tu puerta'),
      tr('Cuando alguien pasa cerca, le llega tu promoción justo a tiempo.'), _NoticeChip(business: true)),
  _Benefit(tr('Canje en caja'), tr('Valida en caja '), tr('en segundos'),
      tr('Escanea el QR del cliente o escribe su código: verás su nombre y su foto.'), _ValidChip()),
  _Benefit(tr('Tus promociones'), tr('Publica una oferta '), tr('de volada'),
      tr('2x1, descuento, producto gratis o precio especial, con el horario que tú elijas.'), _CreateChip()),
  _Benefit(tr('Resultados'), tr('Mira lo que '), tr('funciona'),
      tr('Vistas, cupones y canjes de cada promoción, para saber qué te trae clientes.'), _StatsChip()),
  _Benefit(tr('Todo listo'), tr('Tu negocio, '), tr('listo para crecer'),
      tr('Manéjalo desde la app o desde el panel web, cuando quieras.'), _WebChip()),
];

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  VideoPlayerController? _video;
  bool _videoReady = false;
  int _index = 0;
  bool _held = false;
  bool _busy = false;
  bool _permsGranted = false;
  bool _onSegment = true;
  DateTime _lastSeek = DateTime(2000);

  bool get _isBusiness {
    final to = widget.to;
    if (to != null) return to.startsWith('/business');
    return ref.read(isBusinessOwnerProvider);
  }

  List<_Benefit> get _slides => _isBusiness ? _business : _customer;
  bool get _last => _index == _slides.length - 1;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this, duration: _segment)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && !_last) _go(_index + 1);
      });
    _progress.forward();
    _initVideo();
    _checkPermissions();
  }

  Future<void> _initVideo() async {
    final c = VideoPlayerController.asset(
      'assets/video/intro.mp4',
      // Muted, and never stops the music someone is listening to.
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _video = c;
    try {
      await c.initialize();
      await c.setVolume(0);
      c.addListener(_keepInSegment);
      if (_index > 0) _seek(_segment * _index);
      if (!_held) await c.play();
      if (mounted) setState(() => _videoReady = true);
    } catch (e) {
      // The still photos stay in place.
      debugPrint('Welcome video: $e');
    }
  }

  void _seek(Duration to) {
    _lastSeek = DateTime.now();
    _video?.seekTo(to);
  }

  /// Each benefit has its own 5 s of video; on the last one, loop it. Until
  /// the video is really on this benefit's clip, its still photo stays on top.
  void _keepInSegment() {
    final c = _video;
    if (c == null || !c.value.isInitialized) return;
    final pos = c.value.position;
    final start = _segment * _index;
    final end = start + _segment - const Duration(milliseconds: 60);
    if (pos >= end) {
      _seek(start + const Duration(milliseconds: 350));
      return;
    }
    final on = pos >= start - const Duration(milliseconds: 250);
    if (on != _onSegment && mounted) setState(() => _onSegment = on);
    if (!on && DateTime.now().difference(_lastSeek) > const Duration(seconds: 1)) _seek(start);
  }

  Future<void> _checkPermissions() async {
    if (_isBusiness) return;
    try {
      final loc = await Permission.locationWhenInUse.status;
      final notif = await Permission.notification.status;
      if (mounted) setState(() => _permsGranted = loc.isGranted && notif.isGranted);
    } catch (_) {}
  }

  void _go(int i) {
    if (i < 0 || i >= _slides.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = i;
      _onSegment = false; // the still photo covers the jump
    });
    _seek(_segment * i);
    _progress
      ..reset()
      ..forward();
    if (!_held) _video?.play();
  }

  void _hold(bool on) {
    setState(() => _held = on);
    if (on) {
      _progress.stop();
      _video?.pause();
    } else {
      _progress.forward();
      _video?.play();
    }
  }

  Future<void> _finish({bool askPermissions = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (askPermissions) {
      try {
        await Permission.locationWhenInUse.request();
        await Permission.notification.request();
      } catch (_) {}
    }
    // Only a page inside the app (the link could come from outside).
    final asked = widget.to;
    final safe = asked != null && asked.startsWith('/') && !asked.startsWith('//') && !asked.startsWith('/welcome');
    final to = safe ? asked : (_isBusiness ? '/business' : '/consumer');
    WelcomeGate.instance.done();
    if (mounted) context.go(to);
  }

  @override
  void dispose() {
    _progress.dispose();
    _video?.removeListener(_keepInSegment);
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    final b = slides[_index];
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Brand + skip
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 10),
                child: Row(
                  children: [
                    const PromofyWordmark(size: 20),
                    const Spacer(),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _last ? 0 : 1,
                      child: TextButton(
                        onPressed: _last ? null : () => _go(slides.length - 1),
                        style: TextButton.styleFrom(
                          backgroundColor: AppTheme.inputFill,
                          foregroundColor: _ink,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                        child: Text(tr('Omitir'),
                            style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                    ),
                  ],
                ),
              ),

              // Video
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _VideoCard(
                    video: _videoReady ? _video : null,
                    showVideo: _onSegment,
                    index: _index,
                    count: slides.length,
                    progress: _progress,
                    chip: b.chip,
                    onTapUp: (d, w) => d.localPosition.dx < w * 0.33 ? _go(_index - 1) : _go(_index + 1),
                    onSwipe: (v) => v < 0 ? _go(_index + 1) : _go(_index - 1),
                    onHold: _hold,
                  ),
                ),
              ),

              // Copy
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                child: SizedBox(
                  height: 158,
                  width: double.infinity,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(a),
                        child: child,
                      ),
                    ),
                    layoutBuilder: (current, previous) =>
                        Stack(alignment: Alignment.topLeft, children: [...previous, if (current != null) current]),
                    child: _Copy(key: ValueKey('${_isBusiness}_$_index'), benefit: b, step: _index + 1),
                  ),
                ),
              ),

              // Actions
              Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, 12 + bottomInset),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _busy
                            ? null
                            : () {
                                if (!_last) return _go(_index + 1);
                                _finish(askPermissions: !_isBusiness && !_permsGranted);
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ink,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: _ink.withOpacity(0.6),
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Row(
                            key: ValueKey(_last),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                !_last
                                    ? tr('Siguiente')
                                    : _isBusiness
                                        ? tr('Ir a mi panel')
                                        : _permsGranted
                                            ? tr('Empezar')
                                            : tr('Activar avisos y arrancar'),
                                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(width: 10),
                              Icon(
                                _last && !_isBusiness && !_permsGranted
                                    ? Icons.notifications_active_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 44,
                      child: _last && !_isBusiness && !_permsGranted
                          ? TextButton(
                              onPressed: _busy ? null : () => _finish(),
                              child: Text(tr('Ahorita no'),
                                  style: TextStyle(
                                      fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: _grey)),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Video card ──────────────────────────────────────────────────────────────

class _VideoCard extends StatelessWidget {
  final VideoPlayerController? video;
  final bool showVideo;
  final int index;
  final int count;
  final Animation<double> progress;
  final Widget chip;
  final void Function(TapUpDetails d, double width) onTapUp;
  final void Function(double velocity) onSwipe;
  final void Function(bool held) onHold;

  const _VideoCard({
    required this.video,
    required this.showVideo,
    required this.index,
    required this.count,
    required this.progress,
    required this.chip,
    required this.onTapUp,
    required this.onSwipe,
    required this.onHold,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final v = video;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => onTapUp(d, c.maxWidth),
        onLongPressStart: (_) => onHold(true),
        onLongPressEnd: (_) => onHold(false),
        onHorizontalDragEnd: (d) {
          final vx = d.primaryVelocity ?? 0;
          if (vx.abs() > 200) onSwipe(vx);
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: const Color(0xFF1B1C20),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Still photo of the benefit's clip: shown at once, and kept if
              // the phone cannot play the video.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Image.asset(
                  'assets/video/intro_$index.jpg',
                  key: ValueKey(index),
                  fit: BoxFit.cover,
                  width: c.maxWidth,
                  height: c.maxHeight,
                  gaplessPlayback: true,
                ),
              ),
              if (v != null && v.value.isInitialized)
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: showVideo ? 1 : 0,
                  child: FittedBox(
                    fit: BoxFit.cover,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(width: v.value.size.width, height: v.value.size.height, child: VideoPlayer(v)),
                  ),
                ),

              // Soft shade under the progress bars and the card
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x59000000), Color(0x00000000), Color(0x00000000), Color(0x4D000000)],
                    stops: [0, 0.22, 0.62, 1],
                  ),
                ),
              ),

              // Progress, one bar per benefit
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: AnimatedBuilder(
                  animation: progress,
                  builder: (_, __) => Row(
                    children: List.generate(count, (i) {
                      final fill = i < index ? 1.0 : (i == index ? progress.value : 0.0);
                      return Expanded(
                        child: Container(
                          height: 3,
                          margin: EdgeInsets.only(right: i == count - 1 ? 0 : 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: fill.clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),

              // A piece of the real app for each benefit
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 380),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
                        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(a), child: child),
                      ),
                    ),
                    child: KeyedSubtree(key: ValueKey('chip_$index'), child: chip),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ─── Copy ────────────────────────────────────────────────────────────────────

class _Copy extends StatelessWidget {
  final _Benefit benefit;
  final int step;
  const _Copy({super.key, required this.benefit, required this.step});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${step.toString().padLeft(2, '0')}  ·  ${benefit.eyebrow.toUpperCase()}',
          style: const TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: _blue,
          ),
        ),
        const SizedBox(height: 10),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: benefit.title),
            TextSpan(
              text: benefit.highlight,
              style: const TextStyle(
                fontFamily: 'InstrumentSerif',
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w400,
                fontSize: 32,
                letterSpacing: -0.2,
                color: _blue,
              ),
            ),
          ]),
          maxLines: 2,
          style: const TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 27,
            height: 1.15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.9,
            color: _ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          benefit.text,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14.5, height: 1.45, color: _grey),
        ),
      ],
    );
  }
}

// ─── Pieces of the app shown on the video ────────────────────────────────────

/// White rounded card like the app's own tiles.
class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _Card({required this.child, this.padding = const EdgeInsets.all(12)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: child,
    );
  }
}

class _Row extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final String? overline;
  const _Row({required this.leading, required this.title, required this.subtitle, this.trailing, this.overline});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (overline != null) ...[
                  Text(overline!,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 11, fontWeight: FontWeight.w600, color: _grey)),
                  const SizedBox(height: 2),
                ],
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 2),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: _grey)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  const _Tile(this.icon, {this.bg = AppTheme.accentSoft, this.fg = AppTheme.accentDeep});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13)),
      child: Icon(icon, color: fg, size: 22),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const _Pill(this.text, {this.bg = _blue, this.fg = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, fontWeight: FontWeight.w800, color: fg)),
    );
  }
}

class _DealChip extends StatelessWidget {
  const _DealChip();
  @override
  Widget build(BuildContext context) => _Row(
        leading: _Tile(Icons.local_cafe_rounded),
        title: tr('2x1 en capuchino'),
        subtitle: tr('Café de la esquina · a 180 m'),
        trailing: _Pill('2x1'),
      );
}

class _NoticeChip extends StatelessWidget {
  final bool business;
  const _NoticeChip({this.business = false});
  @override
  Widget build(BuildContext context) => _Row(
        leading: const PromofyLogo(size: 40),
        overline: tr('Promofy · ahora'),
        title: business ? tr('Estás a 80 m de tu negocio') : tr('Estás a 80 m de una panadería'),
        subtitle: business ? tr('Así ve tu oferta quien pasa cerca') : tr('20% en pan dulce hasta las 12:00'),
      );
}

class _QrChip extends StatelessWidget {
  const _QrChip();
  @override
  Widget build(BuildContext context) => _Row(
        leading: Container(
          width: 46,
          height: 46,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.dividerColor),
          ),
          child: QrImageView(data: 'promofy-ejemplo', padding: EdgeInsets.zero, gapless: true),
        ),
        title: tr('Enséñalo en caja'),
        subtitle: tr('Código 4F7K-29'),
        trailing: _Pill(tr('Válido'), bg: Color(0xFFE3F7EC), fg: Color(0xFF0E8A45)),
      );
}

class _WalletChip extends StatelessWidget {
  const _WalletChip();
  @override
  Widget build(BuildContext context) => _Row(
        leading: _Tile(Icons.account_balance_wallet_rounded),
        title: tr('Guardado en tu cartera'),
        subtitle: tr('Sin conexión · Imagen o PDF'),
        trailing: Icon(Icons.download_rounded, color: _ink, size: 22),
      );
}

class _InterestsChip extends StatelessWidget {
  const _InterestsChip();
  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.restaurant_rounded, tr('Restaurantes'), true),
      (Icons.local_cafe_rounded, tr('Cafés'), true),
      (Icons.local_bar_rounded, tr('Bares'), false),
      (Icons.bakery_dining_rounded, tr('Panaderías'), true),
      (Icons.local_shipping_rounded, tr('Food trucks'), false),
    ];
    return _Card(
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (icon, label, on) in items)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: on ? _ink : AppTheme.inputFill,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: on ? Colors.white : _ink),
                  const SizedBox(width: 5),
                  Text(label,
                      style: TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: on ? Colors.white : _ink)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FreeChip extends StatelessWidget {
  const _FreeChip();
  @override
  Widget build(BuildContext context) {
    final items = [tr('Gratis'), tr('Cero spam'), tr('Tú decides')];
    return _Card(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final t in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(color: AppTheme.accentSoft, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, size: 14, color: AppTheme.accentDeep),
                ),
                const SizedBox(width: 6),
                Text(t,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
              ],
            ),
        ],
      ),
    );
  }
}

class _MapChip extends StatelessWidget {
  const _MapChip();
  @override
  Widget build(BuildContext context) => _Row(
        leading: _Tile(Icons.place_rounded),
        title: tr('Tu oferta, en el mapa'),
        subtitle: tr('Visible para quien está cerca'),
        trailing: _Pill('-20%'),
      );
}

class _ValidChip extends StatelessWidget {
  const _ValidChip();
  @override
  Widget build(BuildContext context) => _Row(
        leading: _Tile(Icons.check_rounded, bg: Color(0xFFE3F7EC), fg: Color(0xFF0E8A45)),
        title: tr('Promoción aplicada'),
        subtitle: tr('Código 4F7K-29 · 2x1 en capuchino'),
      );
}

class _CreateChip extends StatelessWidget {
  const _CreateChip();
  @override
  Widget build(BuildContext context) => _Row(
        leading: _Tile(Icons.add_rounded, bg: _ink, fg: Colors.white),
        title: tr('Nueva promoción'),
        subtitle: tr('2x1 · Descuento · Gratis · Precio'),
      );
}

class _StatsChip extends StatelessWidget {
  const _StatsChip();
  @override
  Widget build(BuildContext context) {
    final stats = [(tr('Vistas'), Icons.visibility_rounded), (tr('Cupones'), Icons.confirmation_number_rounded), (tr('Canjes'), Icons.qr_code_2_rounded)];
    return _Card(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          for (final (label, icon) in stats)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: AppTheme.accentDeep),
                  const SizedBox(height: 4),
                  Text(label,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w700, color: _ink)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _WebChip extends StatelessWidget {
  const _WebChip();
  @override
  Widget build(BuildContext context) => _Row(
        leading: _Tile(Icons.laptop_mac_rounded),
        title: tr('También en la web'),
        subtitle: tr('Tu panel, con el mismo correo'),
      );
}
