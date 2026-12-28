import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/supabase_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/promotion.dart';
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
import '../screens/consumer/business_page_screen.dart';
import '../screens/consumer/profile_screen.dart';
import '../screens/consumer/redemption_screen.dart';
import '../screens/consumer/coupons_screen.dart';
import '../screens/consumer/order_screen.dart';
import '../screens/consumer/booking_screen.dart';
import '../screens/consumer/order_status_screen.dart';
import '../screens/business/business_shell.dart';
import '../screens/business/business_home_screen.dart';
import '../screens/business/create_promotion_screen.dart';
import '../screens/business/analytics_screen.dart';
import '../screens/business/inbox_screen.dart';
import '../screens/business/qr_scanner_screen.dart';
import '../screens/business/business_profile_screen.dart';
import '../screens/business/business_form_screen.dart';
import '../models/business.dart';
import '../screens/business/subscription_screen.dart';
import '../screens/business/loyalty_settings_screen.dart';
import '../screens/shared/splash_screen.dart';
import '../screens/shared/welcome_screen.dart';
import '../services/welcome_gate.dart';
import '../screens/consumer/account_screen.dart';
import '../screens/shared/support_screen.dart';

/// Built once. Sign-in, sign-out and the welcome intro make it look at its
/// redirects again (WelcomeGate), instead of rebuilding the router, which used
/// to send people back through the splash after every login.
final routerProvider = Provider<GoRouter>((ref) {
  final gate = WelcomeGate.instance;

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: gate,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (loc == '/splash') return null;

      // A real session, not just "an auth event happened" (after sign-up with
      // email confirmation there is an event but no session).
      final isLoggedIn = SupabaseService.auth.currentSession != null;
      final isAuthRoute = loc.startsWith('/auth');

      if (!isLoggedIn) return isAuthRoute ? null : '/auth/login';
      if (isAuthRoute && loc != '/auth/role-select') return '/consumer';

      // Once after each sign-in: the welcome intro, then where they were going.
      if (gate.pending && loc != '/welcome' && loc != '/auth/role-select') {
        return '/welcome?to=${Uri.encodeQueryComponent(state.uri.toString())}';
      }

      // New customers pick their city and interests once before browsing.
      if (loc.startsWith('/consumer') && !UserPrefs.current.setupDone) {
        return '/setup';
      }

      return null;
    },
    routes: [
      // Launch + the intro shown once after each sign-in
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, s) => WelcomeScreen(to: s.uri.queryParameters['to'])),

      // Auth
      GoRoute(path: '/auth/login', builder: (_, s) => LoginScreen(initialEmail: s.uri.queryParameters['email'])),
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
      GoRoute(path: '/support', builder: (_, __) => const SupportScreen()),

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
            builder: (_, state) => CouponsScreen(
              key: ValueKey(state.uri.queryParameters['tab']),
              initialTab: state.uri.queryParameters['tab'],
            ),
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
          // From the notification's «Quiero mi cupón» button.
          claimNow: state.uri.queryParameters['claim'] == '1',
        ),
      ),
      GoRoute(
        path: '/consumer/business/:id',
        builder: (_, state) => BusinessPageScreen(
          businessId: state.pathParameters['id']!,
          from: state.extra is Promotion ? state.extra as Promotion : null,
        ),
      ),
      GoRoute(
        path: '/consumer/redemption/:id',
        builder: (_, state) => RedemptionScreen(
          redemptionId: state.pathParameters['id']!,
        ),
      ),
      // Pickup / delivery orders and appointments (migration 020).
      GoRoute(
        path: '/consumer/order/:businessId',
        builder: (_, state) => OrderScreen(
          businessId: state.pathParameters['businessId']!,
          mode: state.uri.queryParameters['mode'] == 'delivery' ? 'delivery' : 'pickup',
          promotionId: state.uri.queryParameters['promo'],
        ),
      ),
      GoRoute(
        path: '/consumer/book/:businessId',
        builder: (_, state) => BookingScreen(
          businessId: state.pathParameters['businessId']!,
          serviceId: state.uri.queryParameters['service'],
          promotionId: state.uri.queryParameters['promo'],
        ),
      ),
      GoRoute(
        path: '/consumer/orders',
        builder: (_, __) => const MyOrdersScreen(),
      ),
      GoRoute(
        path: '/consumer/orders/:id',
        builder: (_, state) => OrderStatusScreen(
          orderId: state.pathParameters['id']!,
          justPlaced: state.uri.queryParameters['new'] == '1',
        ),
      ),
      GoRoute(
        path: '/consumer/appointments/:id',
        builder: (_, state) => AppointmentStatusScreen(
          appointmentId: state.pathParameters['id']!,
          justBooked: state.uri.queryParameters['new'] == '1',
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
            path: '/business/inbox',
            builder: (_, state) => InboxScreen(initialTab: state.uri.queryParameters['tab'] == 'citas' ? 1 : 0),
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
      // Store form: edit the store passed as `extra`, or add a new one.
      GoRoute(
        path: '/business/profile/edit',
        builder: (_, state) => BusinessFormScreen(business: state.extra is Business ? state.extra as Business : null),
      ),
      GoRoute(
        path: '/business/profile/new',
        builder: (_, __) => const BusinessFormScreen(),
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
      GoRoute(
        path: '/business/loyalty',
        builder: (_, __) => const LoyaltySettingsScreen(),
      ),
    ],
  );
});
