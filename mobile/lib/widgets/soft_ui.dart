import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../config/theme.dart';

/// Soft, airy UI kit: rounded white sheets, grey square icon buttons,
/// pastel stat tiles, black call-to-action cards and big bold titles.
class Soft {
  static const ink = Color(0xFF111215);
  static const grey = Color(0xFFF2F3F5);
  static const muted = Color(0xFF9EA3AE);
  static const blueTile = Color(0xFFE4EEFF);
  static const mintTile = Color(0xFFEAF7E4);
  static const greyTile = Color(0xFFF0F1F3);

  /// The mint → sky gradient used behind full-screen deal pages.
  static const skyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF8FD3F4), Color(0xFFB9F0D6), Color(0xFF9EC9FF)],
    stops: [0.0, 0.45, 1.0],
  );

  static const TextStyle hello = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 30,
    height: 1.1,
    fontWeight: FontWeight.w800,
    color: Color(0xFFC4C7CE),
    letterSpacing: -0.6,
  );

  static const TextStyle display = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 30,
    height: 1.1,
    fontWeight: FontWeight.w800,
    color: ink,
    letterSpacing: -0.6,
  );

  static const TextStyle section = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: ink,
  );

  static const TextStyle label = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: muted,
  );

  static List<BoxShadow> get float => [
        BoxShadow(
          color: const Color(0xFF111215).withOpacity(0.07),
          blurRadius: 30,
          offset: const Offset(0, 12),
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
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background ?? Soft.grey,
      borderRadius: BorderRadius.circular(size * 0.34),
      child: InkWell(
        borderRadius: BorderRadius.circular(size * 0.34),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.42, color: color ?? Soft.ink),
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
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Photo(url, width: size, height: size, radius: BorderRadius.circular(radius - 2)),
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
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Icon(icon, size: 20, color: Soft.ink),
    );
    final text = Column(
      crossAxisAlignment: vertical ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: vertical ? 24 : 17,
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
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(26)),
        child: vertical
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [chip, const SizedBox(height: 16), text],
              )
            : Row(children: [chip, const SizedBox(width: 12), Expanded(child: text)]),
      ),
    );
  }
}

/// Black gradient card with a headline and two pill buttons.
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
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF55585F), Color(0xFF1B1C20), Color(0xFF0A0A0C)],
        ),
        boxShadow: Soft.float,
      ),
      child: Column(
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 19,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              )),
          const SizedBox(height: 20),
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
      color: dark ? Colors.white.withOpacity(0.14) : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Center(
            child: Text(label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: dark ? Colors.white : Soft.ink,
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
      borderRadius: BorderRadius.circular(22),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: loading ? null : onTap,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Soft.ink))
              else ...[
                Text(label,
                    style: const TextStyle(
                        fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w500, color: Soft.ink)),
                const SizedBox(width: 10),
                Icon(icon, size: 22, color: Soft.ink),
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

  static const _days = ['mo', 'tu', 'we', 'th', 'fr', 'sa', 'su'];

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
                  color: on ? const Color(0xFFD4E3FF) : Soft.greyTile,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 5),
              Text(_days[i],
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9.5,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                    color: on ? Soft.ink : Soft.muted,
                  )),
            ],
          ),
        );
      }),
    );
  }
}
