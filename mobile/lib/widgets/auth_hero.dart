import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:video_player/video_player.dart';
import '../config/theme.dart';
import 'package:promofy/config/i18n.dart';

/// Sign-in and sign-up layout: real food footage (the welcome video's clips)
/// behind, with a white sheet holding the form.
///
/// The sheet takes the height its form needs and the video gets the rest, so
/// every field and button is on screen without scrolling on phones from
/// 667 pt tall (it only scrolls when the keyboard is open or the text is
/// enlarged). On tablets the form is a centred card over the video.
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

  /// True on phones shorter than about 740 pt (iPhone SE, small Androids):
  /// the forms use tighter spacing there.
  static bool compact(BuildContext context) => MediaQuery.sizeOf(context).height < 740;

  /// True on tablets, where the form is a card in the middle of the screen.
  static bool wide(BuildContext context) => MediaQuery.sizeOf(context).shortestSide >= 600;

  @override
  Widget build(BuildContext context) {
    final isWide = wide(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: isWide ? Colors.black : Colors.white,
        body: Stack(
          children: [
            // Tablets: the footage fills the screen behind a centred card.
            // Phones: it only fills the space above the form (see _phoneLayout).
            if (isWide) ...[
              Positioned.fill(child: LoopingIntroVideo(clip: clip)),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x66000000), Color(0x14000000), Color(0x8C000000), Color(0xB3000000)],
                      stops: [0, 0.25, 0.55, 1],
                    ),
                  ),
                ),
              ),
            ],
            Positioned.fill(child: isWide ? _wideLayout(context) : _phoneLayout(context)),
            PositionedDirectional(
              top: MediaQuery.paddingOf(context).top + 6,
              end: 12,
              child: const LanguageButton(light: true),
            ),
            if (onBack != null)
              PositionedDirectional(
                top: MediaQuery.paddingOf(context).top + 6,
                start: 12,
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

  Widget _headline({required double size, TextAlign align = TextAlign.start}) {
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: title),
        TextSpan(
          text: highlight,
          style: TextStyle(
            fontFamily: 'InstrumentSerif',
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w400,
            fontSize: size * 1.2,
            letterSpacing: -0.2,
          ),
        ),
      ]),
      textAlign: align,
      style: TextStyle(
        fontFamily: 'Jakarta',
        fontSize: size,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
        color: Colors.white,
        shadows: const [Shadow(color: Color(0x55000000), blurRadius: 18)],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.12, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _titles(bool tight) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(sheetTitle,
            style: TextStyle(
                fontFamily: 'Jakarta',
                fontSize: tight ? 22 : 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: AppTheme.textPrimary)),
        if (!tight) ...[
          const SizedBox(height: 4),
          Text(sheetSubtitle,
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary)),
        ],
      ],
    );
  }

  /// Radius of the form sheet's top corners; the video runs this far under
  /// the sheet so the corners show footage, not a white gap.
  static const double _sheetRadius = 32;

  Widget _phoneLayout(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final tight = compact(context);
    // The form sheet takes the height it needs; the video frames exactly the
    // space left above it, whatever the phone's size. (Filling the whole
    // screen instead zoomed into the middle of the footage, so only a blurry
    // close-up showed above the form.) With the keyboard open the page
    // scrolls and the video shrinks to the headline.
    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      bottom: -_sheetRadius,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          LoopingIntroVideo(clip: clip),
                          // Darker at the top for the status bar and logo.
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x73000000), Color(0x0F000000), Color(0x0F000000)],
                                stops: [0, 0.35, 1],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(onBack != null ? 72 : 24, pad.top + 14, 24, 0),
                          child: const Align(alignment: AlignmentDirectional.centerStart, child: _WhiteWordmark()),
                        ),
                        // A soft dark band behind the headline keeps it
                        // readable on bright frames of the video.
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0x8C000000)],
                            ),
                          ),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(24, tight ? 28 : 40, 24, tight ? 18 : 24),
                            child: _headline(size: tight ? 25 : 30),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(_sheetRadius)),
                  boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 30, offset: Offset(0, -6))],
                ),
                padding: EdgeInsets.only(bottom: pad.bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                      padding: EdgeInsets.fromLTRB(24, tight ? 14 : 20, 24, 0),
                      child: _titles(tight),
                    ),
                    child,
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _wideLayout(BuildContext context) {
    final showHeadline = MediaQuery.sizeOf(context).height >= 760;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 16, 32, 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsetsDirectional.only(start: onBack != null ? 48 : 0),
                    child: const Align(alignment: AlignmentDirectional.centerStart, child: _WhiteWordmark()),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showHeadline) ...[
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: _headline(size: 40, align: TextAlign.center),
                            ),
                          ),
                          const SizedBox(height: 28),
                        ],
                        Center(
                          child: Container(
                            width: 460,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 40, offset: Offset(0, 16))],
                            ),
                            padding: const EdgeInsets.fromLTRB(8, 26, 8, 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: _titles(false)),
                                child,
                              ],
                            ),
                          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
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
