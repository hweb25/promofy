import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Decides when the welcome intro shows: once after each real sign-in
/// (password, Google, the code or link from the confirmation email), never
/// on a normal app start or a background token refresh.
///
/// It also tells the router to look at its redirects again whenever the
/// account changes, so the router is built once instead of on every auth event.
class WelcomeGate extends ChangeNotifier {
  WelcomeGate._();
  static final WelcomeGate instance = WelcomeGate._();

  static const _key = 'welcome_pending';
  bool _pending = false;
  StreamSubscription<AuthState>? _sub;

  /// True from a sign-in until the intro is finished or skipped.
  bool get pending => _pending;

  Future<void> init() async {
    try {
      final sp = await SharedPreferences.getInstance();
      // Kept on the phone so an intro cut short (app closed) shows next time.
      _pending = (sp.getBool(_key) ?? false) && SupabaseService.auth.currentSession != null;
    } catch (_) {}
    _sub ??= SupabaseService.auth.onAuthStateChange.listen((s) {
      if (s.event == AuthChangeEvent.signedIn && s.session != null) {
        _save(true);
      } else if (s.event == AuthChangeEvent.signedOut) {
        _save(false);
      }
      notifyListeners();
    }, onError: (_) {});
  }

  /// The intro was seen (or skipped) for this sign-in.
  void done() {
    _save(false);
    notifyListeners();
  }

  void _save(bool v) {
    _pending = v;
    SharedPreferences.getInstance().then((sp) => sp.setBool(_key, v)).catchError((_) => false);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
