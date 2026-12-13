import 'package:flutter/material.dart';
import '../config/theme.dart';

/// Google and Facebook buttons side by side, used on the sign-in and the
/// create-account screens (with either one, a new account is made on first use).
class SocialSignInRow extends StatelessWidget {
  final VoidCallback onGoogle;
  final VoidCallback onFacebook;
  final double height;

  const SocialSignInRow({super.key, required this.onGoogle, required this.onFacebook, this.height = 50});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SocialButton(
            icon: Icons.g_mobiledata,
            label: 'Google',
            height: height,
            color: const Color(0xFFDB4437),
            onTap: onGoogle,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _SocialButton(
            icon: Icons.facebook,
            label: 'Facebook',
            height: height,
            color: const Color(0xFF1877F2),
            onTap: onFacebook,
          ),
        ),
      ],
    );
  }
}

/// Thin line with a short label in the middle ("o entra con").
class OrDivider extends StatelessWidget {
  final String label;
  const OrDivider(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppTheme.dividerColor, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Jakarta',
              color: AppTheme.textLight,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Expanded(child: Divider(color: AppTheme.dividerColor, thickness: 1)),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final double height;

  const _SocialButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.dividerColor, width: 1.5),
          boxShadow: AppTheme.softShadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
