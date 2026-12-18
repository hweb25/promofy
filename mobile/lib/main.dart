import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'config/theme.dart';
import 'config/router.dart';
import 'services/supabase_service.dart';
import 'services/notification_service.dart';
import 'providers/prefs_provider.dart';
import 'services/proximity_service.dart';
import 'services/deal_alerts.dart';
import 'services/welcome_gate.dart';
import 'services/app_mode.dart';
import 'package:promofy/config/i18n.dart';

// Background message handler - must be top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Deal pushes are data-only so we can draw the rich card + play the chime.
  if (message.notification == null && message.data['title'] != null) {
    await NotificationService().showFromPush(message.data);
  }
}

void main() async {
  // Catch all Flutter errors
  FlutterError.onError = (details) {
    debugPrint('Flutter error: ${details.exceptionAsString()}');
  };

  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // The saved language (or the phone's on first launch). Dates follow it.
    await initAppLang();

    // Lock orientation
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Initialize Firebase
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    } catch (e) {
      debugPrint('Firebase init error: $e');
    }

    // Initialize Supabase
    try {
      await SupabaseService.initialize();
    } catch (e) {
      debugPrint('Supabase init error: $e');
    }

    // Setup choices kept on the phone (city + interests); upload any that
    // could not reach the server last time.
    await PrefsStore.init();
    await AppMode.init();
    unawaited(PrefsStore.syncIfNeeded().catchError((_) {}));

    // Shows the welcome intro once after each sign-in.
    try {
      await WelcomeGate.instance.init();
    } catch (e) {
      debugPrint('Welcome gate init error: $e');
    }

    // Set status bar style
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    runApp(const ProviderScope(child: PromofyApp()));

    // Hourly check for new nearby deals while the app is closed (Android).
    unawaited(scheduleDealAlerts());

    // Initialize notifications AFTER app is running (non-blocking)
    try {
      final notificationService = NotificationService();
      notificationService.initialize().then((_) {
        // Start proximity monitoring after notifications are ready
        debugPrint('Starting proximity monitoring...');
        ProximityService().startMonitoring();
      }).catchError((e) {
        debugPrint('Notification init error: $e');
        // Start proximity anyway
        ProximityService().startMonitoring();
      });
    } catch (e) {
      debugPrint('Notification setup error: $e');
    }
  }, (error, stack) {
    debugPrint('Uncaught error: $error');
    debugPrint('Stack: $stack');
  });
}

class PromofyApp extends ConsumerStatefulWidget {
  const PromofyApp({super.key});

  @override
  ConsumerState<PromofyApp> createState() => _PromofyAppState();
}

class _PromofyAppState extends ConsumerState<PromofyApp> {
  @override
  void initState() {
    super.initState();
    appLangNotifier.addListener(_onLang);
  }

  @override
  void dispose() {
    appLangNotifier.removeListener(_onLang);
    super.dispose();
  }

  /// A new language redraws every screen in place (texts come from tr(), not
  /// from inherited widgets), so nobody loses what they were typing.
  void _onLang() {
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void mark(Element e) {
        e.markNeedsBuild();
        e.visitChildren(mark);
      }

      if (mounted) (context as Element).visitChildren(mark);
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    NotificationService.router = router;
    final lang = appLang;

    return MaterialApp.router(
      title: 'Promofy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      routerConfig: router,
      locale: lang.locale,
      supportedLocales: const [Locale('es', 'MX'), Locale('es'), Locale('en'), Locale('fr'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
