import 'package:promofy/config/i18n.dart';
class AppConfig {
  // Public client values (the anon key is safe to ship; access is enforced by RLS).
  static const String supabaseUrl = 'https://dgaspeqiaazcqaatjedr.supabase.co';

  /// Page the "Confirmar mi correo" button in the sign-up email opens.
  static const String emailConfirmedUrl = 'https://app.promofy.com.mx/auth/confirmado?app=1';

  /// Page the "Cambiar mi contraseña" button in the reset email opens (the app uses the code instead).
  static const String passwordResetUrl = 'https://app.promofy.com.mx/auth/nueva-contrasena?app=1';

  /// Business application form (fiscal data, documents, contract) on the web dashboard.
  static const String businessApplicationUrl = 'https://app.promofy.com.mx/dashboard/solicitud';

  /// Orders, appointments and their settings live in the web panel for now.
  static const String businessOrdersUrl = 'https://app.promofy.com.mx/dashboard/orders';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRnYXNwZXFpYWF6Y3FhYXRqZWRyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MzgxODAsImV4cCI6MjExMjQxNDE4MH0.v3ZOu-WlFllF3lNUCF1H5NfyLgIZRJWd04AJLar7VUU';

  // Geofencing defaults
  static const int defaultGeofenceRadiusMeters = 500;
  static const int maxDailyNotifications = 2;
  static const int cooldownHours = 24;
  static const int qrCodeExpiryMinutes = 30;

  // Notification reach of each package in meters: Local 2 km, Zona 5 km,
  // Ciudad (whole city), Estado (whole state). Same as tier_radius() in
  // supabase/migrations/011_package_reach.sql and web-dashboard/src/lib/plans.ts.
  static const Map<String, int> tierRadiusMeters = {
    'free': 2000,
    'premium': 5000,
    'gold': 30000,
    'state': 250000,
  };

  // Subscription tier promotion limits
  static const Map<String, int> tierPromotionLimits = {
    'free': 1,
    'premium': 3,
    'gold': 999, // unlimited
    'state': 999, // unlimited
  };

  /// Plan name shown to the business, same as the web: Local, Zona, Ciudad, Estado.
  static String tierName(String tier) => switch (tier) {
        'premium' => tr('Zona'),
        'gold' => tr('Ciudad'),
        'state' => tr('Estado'),
        _ => tr('Local'),
      };
}
