import 'package:flutter/material.dart';

/// The Promofy app icon (tag + pin + signal) as a rounded square.
class PromofyLogo extends StatelessWidget {
  final double size;
  const PromofyLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: Image.asset('assets/images/promofy_icon.png', width: size, height: size, fit: BoxFit.cover),
    );
  }
}

/// Blue symbol + "Promo" (blue) "fy" (ink), as on the web dashboard.
/// For white backgrounds.
class PromofyWordmark extends StatelessWidget {
  final double size;
  const PromofyWordmark({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/images/promofy_symbol_blue.png', width: size * 1.35, height: size * 1.35),
        SizedBox(width: size * 0.28),
        Text.rich(
          const TextSpan(children: [
            TextSpan(text: 'Promo', style: TextStyle(color: Color(0xFF2F6BFF))),
            TextSpan(text: 'fy', style: TextStyle(color: Color(0xFF111215))),
          ]),
          style: TextStyle(fontFamily: 'Jakarta', fontSize: size, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        ),
      ],
    );
  }
}
