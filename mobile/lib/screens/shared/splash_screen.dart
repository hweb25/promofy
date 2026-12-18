import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/app_mode.dart';
import '../../services/supabase_service.dart';
import '../../widgets/promofy_logo.dart';
import 'package:promofy/config/i18n.dart';

/// Launch screen: white, the Promofy mark, under a second. The same look as
/// the phone's own launch screen and the web dashboard, so opening the app is
/// one calm step. The intro with the app's benefits comes after signing in
/// (see WelcomeScreen), once per sign-in.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    final shown = Future.delayed(const Duration(milliseconds: 900));
    String to = '/auth/login';
    try {
      if (SupabaseService.auth.currentSession != null) {
        to = '/consumer';
        // Open on the side used last time; the business panel only for
        // accounts that have one.
        if (AppMode.last != 'business') {
          await shown;
          if (mounted) context.go(to);
          return;
        }
        final profile = await ref
            .read(authServiceProvider)
            .getProfile()
            .timeout(const Duration(milliseconds: 1500), onTimeout: () => null);
        final role = profile?['role'];
        if (role == 'business_owner' || role == 'admin') to = '/business';
      }
    } catch (e) {
      debugPrint('Splash: $e');
    }
    await shown;
    if (mounted) context.go(to);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: const PromofyWordmark(size: 34)
                  .animate()
                  .fadeIn(duration: 420.ms, curve: Curves.easeOut)
                  .scaleXY(begin: 0.94, end: 1, duration: 520.ms, curve: Curves.easeOutCubic),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 28,
              child: Text(
                tr('Ofertas chidas cerca de ti'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'InstrumentSerif',
                  fontStyle: FontStyle.italic,
                  fontSize: 18,
                  color: AppTheme.textSecondary,
                ),
              ).animate().fadeIn(delay: 250.ms, duration: 400.ms),
            ),
          ],
        ),
      ),
    );
  }
}
