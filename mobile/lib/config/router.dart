import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/supabase_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/promotion.dart';
import '../providers/auth_provider.dart';
import '../providers/prefs_provider.dart';
import '../screens/auth/setup_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/role_selection_screen.dart';
import '../screens/consumer/consumer_shell.dart';
import '../screens/consumer/home_screen.dart';
import '../screens/consumer/map_screen.dart';
import '../screens/consumer/promotions_screen.dart';
import '../screens/consumer/promotion_detail_screen.dart';
import '../screens/consumer/profile_screen.dart';
import '../screens/consumer/redemption_screen.dart';
import '../screens/consumer/coupons_screen.dart';
import '../screens/business/business_shell.dart';
import '../screens/business/business_home_screen.dart';
import '../screens/business/create_promotion_screen.dart';
import '../screens/business/analytics_screen.dart';
import '../screens/business/qr_scanner_screen.dart';
import '../screens/business/business_profile_screen.dart';
import '../screens/business/subscription_screen.dart';
import '../screens/shared/splash_screen.dart';
import '../screens/shared/onboarding_screen.dart';
import '../screens/consumer/account_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      // A real session, not just "an auth event happened" (after sign-up with
      // email confirmation there is an event but no session).
      final isLoggedIn = authState.valueOrNull?.session != null || SupabaseService.auth.currentSession != null;
      final isAuthRoute = state.matchedLocation.startsWith('/auth');
      final isSplash = state.matchedLocation == '/splash';
      final isOnboarding = state.matchedLocation == '/onboarding';

      if (isSplash || isOnboarding) return null;

      if (!isLoggedIn && !isAuthRoute) return '/auth/login';
      if (isLoggedIn && isAuthRoute && state.matchedLocation != '/auth/role-select') return '/consumer';

      // New customers pick their city and interests once before browsing.
      if (isLoggedIn && state.matchedLocation.startsWith('/consumer') && !UserPrefs.current.setupDone) {
        return '/setup';
      }

      return null;
    },
    routes: [
      // Splash & Onboarding
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),

      // Auth
      GoRoute(
          path: '/auth/login',
          builder: (_, s) => LoginScreen(initialEmail: s.uri.queryParameters['email'])),
      GoRoute(path: '/auth/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/auth/role-select', builder: (_, __) => const RoleSelectionScreen()),
      GoRoute(
        path: '/setup',
        builder: (_, state) => SetupScreen(
          editing: state.uri.queryParameters['edit'] == '1',
          initialStep: state.uri.queryParameters['step'] == '1' ? 1 : 0,
        ),
      ),
      GoRoute(path: '/account', builder: (_, __) => const AccountScreen()),

      // Consumer App
      ShellRoute(
        builder: (_, __, child) => ConsumerShell(child: child),
        routes: [
          GoRoute(
            path: '/consumer',
            builder: (_, __) => const HomeScreen(),
          ),
          GoRoute(
            path: '/consumer/map',
            builder: (_, __) => const MapScreen(),
          ),
          GoRoute(
            path: '/consumer/promotions',
            builder: (_, state) => PromotionsScreen(
              initialCategory: state.uri.queryParameters['cat'],
              focusSearch: state.uri.queryParameters['search'] == '1',
            ),
          ),
          GoRoute(
            path: '/consumer/coupons',
            builder: (_, __) => const CouponsScreen(),
          ),
          GoRoute(
            path: '/consumer/profile',
            builder: (_, __) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/consumer/promotion/:id',
        builder: (_, state) => PromotionDetailScreen(
          promotionId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/consumer/redemption/:id',
        builder: (_, state) => RedemptionScreen(
          redemptionId: state.pathParameters['id']!,
        ),
      ),

      // Business App
      ShellRoute(
        builder: (_, __, child) => BusinessShell(child: child),
        routes: [
          GoRoute(
            path: '/business',
            builder: (_, __) => const BusinessHomeScreen(),
          ),
          GoRoute(
            path: '/business/analytics',
            builder: (_, __) => const AnalyticsScreen(),
          ),
          GoRoute(
            path: '/business/scanner',
            builder: (_, state) => QrScannerScreen(
              key: ValueKey(state.extra),
              initialCode: state.extra is String ? state.extra as String : null,
            ),
          ),
          GoRoute(
            path: '/business/profile',
            builder: (_, __) => const BusinessProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/business/promotions/create',
        builder: (_, state) => CreatePromotionScreen(
          initial: state.extra is Promotion ? state.extra as Promotion : null,
        ),
      ),
      GoRoute(
        path: '/business/subscription',
        builder: (_, __) => const SubscriptionScreen(),
      ),
    ],
  );
});
