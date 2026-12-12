import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:video_player/video_player.dart';
import '../config/theme.dart';

/// Sign-in and sign-up layout: real footage of cafés, streets and shops at
/// the top (the same clips as the welcome intro), with a white sheet holding
/// the form that slides up over it.
class AuthScaffold extends StatelessWidget {
  final String title;
  final String highlight;
  final String sheetTitle;
  final String sheetSubtitle;
  final Widget child;
  final VoidCallback? onBack;

  /// Which clip of the intro video to start from (0–5).
  final int clip;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.highlight,
    required this.sheetTitle,
    required this.sheetSubtitle,
    required this.child,
    this.onBack,
    this.clip = 0,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final heroH = (size.height * 0.42).clamp(300.0, 420.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            // Video
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: heroH + 40,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LoopingIntroVideo(clip: clip),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x66000000), Color(0x11000000), Color(0x99000000)],
                        stops: [0, 0.4, 1],
                      ),
                    ),
                  ),
                  // Brand + headline
                  Positioned(
                    left: 24,
                    right: 24,
                    top: top + 14,
                    child: Row(
                      children: [
                        if (onBack != null) const SizedBox(width: 48),
                        const _WhiteWordmark(),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 40 + 28,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: title),
                        TextSpan(
                          text: highlight,
                          style: const TextStyle(
                            fontFamily: 'InstrumentSerif',
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w400,
                            fontSize: 36,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ]),
                      style: const TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 30,
                        height: 1.12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                        color: Colors.white,
                        shadows: [Shadow(color: Color(0x55000000), blurRadius: 18)],
                      ),
                    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.12, end: 0, curve: Curves.easeOutCubic),
                  ),
                ],
              ),
            ),

            // Sheet with the form
            Positioned.fill(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: heroH),
                    Container(
                      constraints: BoxConstraints(minHeight: size.height - heroH),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                        boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 30, offset: Offset(0, -6))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Grabber
                          Center(
                            child: Container(
                              margin: const EdgeInsets.only(top: 10),
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppTheme.dividerColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sheetTitle,
                                    style: const TextStyle(
                                        fontFamily: 'Jakarta',
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.6,
                                        color: AppTheme.textPrimary)),
                                const SizedBox(height: 4),
                                Text(sheetSubtitle,
                                    style: const TextStyle(
                                        fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary)),
                              ],
                            ),
                          ),
                          child,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (onBack != null)
              Positioned(
                top: top + 6,
                left: 12,
                child: Material(
                  color: Colors.white.withOpacity(0.18),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onBack,
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WhiteWordmark extends StatelessWidget {
  const _WhiteWordmark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/images/promofy_symbol_white.png', width: 28, height: 28),
        const SizedBox(width: 6),
        const Text('Promofy',
            style: TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: Colors.white)),
      ],
    );
  }
}

/// The intro footage, muted and looping, from one of its clips. Shows the
/// clip's still photo until the video is playing (and keeps it if the phone
/// cannot play it). Never stops music that is already playing.
class LoopingIntroVideo extends StatefulWidget {
  final int clip;
  const LoopingIntroVideo({super.key, this.clip = 0});

  @override
  State<LoopingIntroVideo> createState() => _LoopingIntroVideoState();
}

class _LoopingIntroVideoState extends State<LoopingIntroVideo> {
  VideoPlayerController? _c;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final c = VideoPlayerController.asset(
      'assets/video/intro.mp4',
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _c = c;
    try {
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
      if (widget.clip > 0) await c.seekTo(Duration(seconds: 5 * widget.clip));
      await c.play();
      c.addListener(_onTick);
    } catch (e) {
      debugPrint('Auth video: $e');
    }
  }

  void _onTick() {
    final c = _c;
    if (c == null) return;
    final on = c.value.isInitialized && c.value.isPlaying && c.value.position > Duration.zero;
    if (on != _playing && mounted) setState(() => _playing = on);
  }

  @override
  void dispose() {
    _c?.removeListener(_onTick);
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/video/intro_${widget.clip}.jpg', fit: BoxFit.cover),
        if (c != null && c.value.isInitialized)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 400),
            opacity: _playing ? 1 : 0,
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
            ),
          ),
      ],
    );
  }
}
