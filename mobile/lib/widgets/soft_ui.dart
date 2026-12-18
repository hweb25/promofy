import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import 'package:promofy/config/i18n.dart';

/// Soft, airy UI kit: white sheets, ink-black actions, Promofy-blue highlights.
/// Type: Plus Jakarta Sans, with Instrument Serif italic for greetings.
class Soft {
  static const ink = Color(0xFF111215);
  static const grey = Color(0xFFF2F3F5);
  static const muted = Color(0xFF9EA3AE);
  /// Pale blue tiles behind icons.
  static const blueTile = Color(0xFFE4EEFF);
  static const skyTile = Color(0xFFF2F6FF);

  /// Promofy blue (the logo colour) for tags and highlights, white text on top.
  static const accent = Color(0xFF2F6BFF);
  static const accentDeep = Color(0xFF1A45B5);
  static const greyTile = Color(0xFFF0F1F3);

  /// Ink — buttons and selected states.
  static const brand = AppTheme.primaryColor;
  static const brandDeep = Color(0xFF0B0C0E);

  /// The splash gradient (diagonal), for cards and buttons.
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B2D33), Color(0xFF111215), Color(0xFF0B0C0E)],
  );

  /// The splash gradient (vertical), behind full-screen pages.
  static const brandBackdrop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF2B2D33), Color(0xFF111215), Color(0xFF0B0C0E)],
    stops: [0.0, 0.5, 1.0],
  );

  /// Soft blue glow under brand-coloured elements.
  static List<BoxShadow> get brandGlow => [
        BoxShadow(color: brand.withOpacity(0.22), blurRadius: 14, offset: const Offset(0, 6)),
      ];

  /// Small line above a page title ("Hola,"): Instrument Serif italic,
  /// the one serif accent in the app.
  static const TextStyle hello = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontStyle: FontStyle.italic,
    fontSize: 20,
    height: 1.2,
    fontWeight: FontWeight.w400,
    color: muted,
    letterSpacing: -0.1,
  );

  /// Page title.
  static const TextStyle display = TextStyle(
    fontFamily: 'Jakarta',
    fontSize: 26,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: ink,
    letterSpacing: -0.8,
  );

  static const TextStyle section = TextStyle(
    fontFamily: 'Jakarta',
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: ink,
    letterSpacing: -0.35,
  );

  /// Hairline used for dividers and card borders.
  static const line = Color(0xFFE9EBEF);

  static const TextStyle label = TextStyle(
    fontFamily: 'Jakarta',
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: muted,
  );

  static List<BoxShadow> get float => [
        BoxShadow(
          color: const Color(0xFF111215).withOpacity(0.08),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];
}

/// 48×48 rounded grey square with an icon (back, menu, …).
class SoftIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color? background;
  final Color? color;
  final double size;
  const SoftIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.background,
    this.color,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background ?? Soft.grey,
      borderRadius: BorderRadius.circular(size * 0.3),
      child: InkWell(
        borderRadius: BorderRadius.circular(size * 0.3),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.5, color: color ?? Soft.ink),
        ),
      ),
    );
  }
}

/// Network photo with a soft placeholder and graceful failure.
class Photo extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BorderRadius? radius;
  final IconData fallbackIcon;
  const Photo(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.radius,
    this.fallbackIcon = Icons.storefront_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      color: Soft.blueTile,
      alignment: Alignment.center,
      child: Icon(fallbackIcon, color: AppTheme.primaryColor.withOpacity(0.5)),
    );
    final img = (url == null || url!.isEmpty)
        ? fallback
        : CachedNetworkImage(
            imageUrl: url!,
            width: width,
            height: height,
            fit: BoxFit.cover,
            fadeInDuration: const Duration(milliseconds: 250),
            placeholder: (_, __) => Container(width: width, height: height, color: Soft.greyTile),
            errorWidget: (_, __, ___) => fallback,
          );
    return radius == null ? img : ClipRRect(borderRadius: radius!, child: img);
  }
}

/// Round avatar showing a business logo photo.
class LogoAvatar extends StatelessWidget {
  final String? url;
  final double size;
  final double radius;
  const LogoAvatar(this.url, {super.key, this.size = 44, this.radius = 14});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: Colors.white,
        border: Border.all(color: Soft.line),
      ),
      child: Photo(url, width: size, height: size, radius: BorderRadius.circular(radius - 1)),
    );
  }
}

/// Pastel stat tile with a white icon chip, big value and small caption.
class StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String caption;
  final Color color;
  final bool vertical;
  final VoidCallback? onTap;
  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.caption,
    required this.color,
    this.vertical = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 18, color: Soft.brand),
    );
    final text = Column(
      crossAxisAlignment: vertical ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Jakarta',
              fontSize: vertical ? 20 : 17,
              fontWeight: FontWeight.w700,
              color: Soft.ink,
              height: 1.15,
              letterSpacing: -0.3,
            )),
        const SizedBox(height: 2),
        Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: Soft.label),
      ],
    );
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
        child: vertical
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [chip, const SizedBox(height: 10), text],
              )
            : Row(children: [chip, const SizedBox(width: 12), Expanded(child: text)]),
      ),
    );
  }
}

/// Brand-blue gradient card (the splash colours) with a headline and two pill buttons.
class DarkCta extends StatelessWidget {
  final String title;
  final String primary;
  final String secondary;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;
  const DarkCta({
    super.key,
    required this.title,
    required this.primary,
    required this.secondary,
    required this.onPrimary,
    required this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: Soft.brandGradient,
      ),
      child: Column(
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 16,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              )),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: _Pill(label: secondary, dark: true, onTap: onSecondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: _Pill(label: primary, dark: false, onTap: onPrimary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool dark;
  final VoidCallback onTap;
  const _Pill({required this.label, required this.dark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dark ? Colors.white.withOpacity(0.18) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Center(
            child: Text(label,
                style: TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: dark ? Colors.white : Soft.brand,
                )),
          ),
        ),
      ),
    );
  }
}

/// White pill button with a label and a small trailing icon ("Start ▶").
class WhitePillButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool loading;
  const WhitePillButton({
    super.key,
    required this.label,
    this.icon = Icons.play_arrow_rounded,
    this.onTap,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: loading ? null : onTap,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Soft.ink))
              else ...[
                Text(label,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600, color: Soft.ink)),
                const SizedBox(width: 8),
                Icon(icon, size: 20, color: Soft.ink),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Weekday bars (the "Most active Thursday" widget).
class DayBars extends StatelessWidget {
  final List<int> values; // 7 values, Monday first
  final int highlight;
  const DayBars({super.key, required this.values, required this.highlight});

  /// Two-letter weekday names, Monday first ("lu ma mi…", "mo tu we…").
  static List<String> get _days => appLang == AppLang.es
      ? const ['lu', 'ma', 'mi', 'ju', 'vi', 'sá', 'do']
      : [
          for (var i = 0; i < 7; i++)
            appLang == AppLang.ar
                ? DateFormat('EEEEE', dateLocale).format(DateTime(2024, 1, 1 + i))
                : DateFormat('E', dateLocale).format(DateTime(2024, 1, 1 + i)).substring(0, 2).toLowerCase()
        ];

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<int>(1, (m, v) => v > m ? v : m);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(7, (i) {
        final h = 14 + 26 * (values[i] / maxV);
        final on = i == highlight;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 15,
                height: h,
                decoration: BoxDecoration(
                  color: on ? Soft.brand : Soft.greyTile,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 5),
              Text(_days[i],
                  style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 9.5,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                    color: on ? Soft.brand : Soft.muted,
                  )),
            ],
          ),
        );
      }),
    );
  }
}
