class AppConfig {
  // Public client values (the anon key is safe to ship; access is enforced by RLS).
  static const String supabaseUrl = 'https://dgaspeqiaazcqaatjedr.supabase.co';
  /// Page the "Confirmar mi correo" button in the sign-up email opens.
  static const String emailConfirmedUrl = 'https://dashboardpro.youssefelkarmi.tech/auth/confirmado?app=1';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRnYXNwZXFpYWF6Y3FhYXRqZWRyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MzgxODAsImV4cCI6MjExMjQxNDE4MH0.v3ZOu-WlFllF3lNUCF1H5NfyLgIZRJWd04AJLar7VUU';


  // Geofencing defaults
  static const int defaultGeofenceRadiusMeters = 500;
  static const int maxDailyNotifications = 2;
  static const int cooldownHours = 24;
  static const int qrCodeExpiryMinutes = 30;

  // Subscription tier radius limits (meters)
  static const Map<String, int> tierRadiusLimits = {
    'free': 100,
    'premium': 1000,
    'gold': 5000,
  };

  // Subscription tier promotion limits
  static const Map<String, int> tierPromotionLimits = {
    'free': 1,
    'premium': 3,
    'gold': 999, // unlimited
  };

  /// Plan name shown to the business ("Básico", "Premium", "Gold").
  static String tierName(String tier) => switch (tier) {
        'free' => 'Básico',
        'premium' => 'Premium',
        'gold' => 'Gold',
        _ => tier,
      };
}
