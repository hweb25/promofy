import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import 'supabase_service.dart';
import 'package:promofy/config/i18n.dart';

class AuthService {
  final _auth = SupabaseService.auth;
  final _client = SupabaseService.client;

  /// Make sure this account has a profile row (claims need one). Accounts
  /// created before the sign-up trigger existed may not.
  Future<void> ensureProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      final row = await _client.from('profiles').select('id').eq('id', user.id).maybeSingle();
      if (row == null) {
        await _client.from('profiles').insert({
          'id': user.id,
          'full_name': user.userMetadata?['full_name'] ?? '',
        });
      }
    } catch (_) {}
  }

  /// Resend the "confirm your email" message.
  Future<void> resendConfirmation(String email) async {
    await _auth.resend(type: OtpType.signup, email: email, emailRedirectTo: AppConfig.emailConfirmedUrl);
  }

  /// Confirm a new account with the code from the email. Signs in on success.
  Future<void> verifySignupCode({required String email, required String code}) async {
    await _auth.verifyOTP(type: OtpType.email, email: email.trim(), token: code.trim());
    await ensureProfile();
  }

  // Email/Password Sign Up
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    String role = 'consumer',
  }) async {
    final response = await _auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: AppConfig.emailConfirmedUrl,
      data: {
        'full_name': fullName,
        'role': role,
      },
    );
    return response;
  }

  // Email/Password Sign In
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Google Sign In
  Future<bool> signInWithGoogle() async {
    return await _auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'io.promofy.app://login-callback',
    );
  }

  // Facebook Sign In
  Future<bool> signInWithFacebook() async {
    return await _auth.signInWithOAuth(
      OAuthProvider.facebook,
      redirectTo: 'io.promofy.app://login-callback',
    );
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get current user profile
  Future<Map<String, dynamic>?> getProfile() async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) return null;

    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();
    return response;
  }

  // Update profile
  Future<void> updateProfile(Map<String, dynamic> data) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) return;

    await _client.from('profiles').update(data).eq('id', userId);
  }

  // Update push token
  Future<void> updatePushToken(String token, String platform) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) return;

    await _client.from('profiles').update({
      'push_token': token,
      'device_platform': platform,
    }).eq('id', userId);
  }

  // Password reset: the email has a 6-digit code (and a link for the web).
  Future<void> sendPasswordReset(String email) async {
    await _auth.resetPasswordForEmail(email.trim(), redirectTo: AppConfig.passwordResetUrl);
  }

  /// Checks the code from the reset email, then sets the new password.
  /// Leaves the person signed in.
  Future<void> resetPasswordWithCode({required String email, required String code, required String password}) async {
    await _auth.verifyOTP(type: OtpType.recovery, email: email.trim(), token: code.trim());
    await _auth.updateUser(UserAttributes(password: password));
  }

  // Auth state stream
  Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;

  // Current session
  Session? get currentSession => _auth.currentSession;
  User? get currentUser => _auth.currentUser;
}

/// Auth errors in plain Spanish.
String authErrorEs(Object e) {
  final m = (e is AuthException ? e.message : e.toString()).toLowerCase();
  if (m.contains('email not confirmed')) {
    return tr('Confirma tu correo antes de entrar: escribe el código o abre el enlace que te enviamos (revisa también spam).');
  }
  if (m.contains('token has expired') || m.contains('otp_expired') || (m.contains('token') && m.contains('invalid'))) {
    return tr('Ese código no es correcto o ya caducó. Revisa el último correo o pide otro.');
  }
  if (m.contains('banned')) return tr('Esta cuenta está suspendida. Escríbenos a soporte si crees que es un error.');
  if (m.contains('invalid login credentials')) return tr('Correo o contraseña incorrectos. Vuelve a intentarlo.');
  if (m.contains('different from the old password') || m.contains('same_password')) {
    return tr('Elige una contraseña distinta a la que tenías.');
  }
  if (m.contains('already registered') || m.contains('already been registered') || m.contains('user already exists')) {
    return tr('Ya existe una cuenta con este correo. Inicia sesión.');
  }
  if (m.contains('sending') && m.contains('email')) {
    return tr('No pudimos mandarte el correo de confirmación. Intenta más tarde.');
  }
  if (m.contains('rate limit') || m.contains('too many') || m.contains('security purposes')) {
    return tr('Muchos intentos seguidos. Espérate un minuto y vuelve a intentar.');
  }
  if (m.contains('password') && (m.contains('6') || m.contains('weak') || m.contains('short'))) {
    return tr('La contraseña debe tener al menos 6 caracteres.');
  }
  if (m.contains('invalid') && m.contains('email')) return tr('Ese correo no parece válido.');
  if (m.contains('socket') || m.contains('network') || m.contains('failed host') || m.contains('timed out')) {
    return tr('Sin conexión. Checa tu internet y vuelve a intentar.');
  }
  return tr('Uy, algo falló. Vuelve a intentarlo.');
}
