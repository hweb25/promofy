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
