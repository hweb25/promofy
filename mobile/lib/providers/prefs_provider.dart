import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/es.dart';
import '../config/i18n.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

/// City and interests the user picked in the setup screen.
/// Kept in the account's metadata, so they follow the user to any phone.
class UserPrefs {
  final String? city;
  final List<String> interests;
  final bool setupDone;
  const UserPrefs({this.city, this.interests = const [], this.setupDone = false});

  City? get cityInfo => cityByName(city);

  static UserPrefs fromUser(User? user) {
    final m = user?.userMetadata ?? const {};
    return UserPrefs(
      city: m['city'] as String?,
      interests: (m['interests'] as List?)?.cast<String>() ?? const [],
      setupDone: m['setup_done'] == true,
    );
  }

  Map<String, dynamic> toJson() => {'city': city, 'interests': interests, 'setup_done': setupDone};

  /// Account metadata first; if the server copy is missing (e.g. it could not
  /// be saved yet) fall back to the copy kept on this phone.
  static UserPrefs get current {
    final user = SupabaseService.auth.currentUser;
    final remote = fromUser(user);
    if (remote.setupDone) return remote;
    final local = PrefsStore.read(user?.id);
    return local ?? remote;
  }
}

/// On-device copy of the setup choices, so the setup never blocks on the network.
class PrefsStore {
  static SharedPreferences? _sp;
  static Future<void> init() async {
    _sp = await SharedPreferences.getInstance();
  }

  static String _key(String uid) => 'user_prefs_$uid';

  /// The account's copy, else the copy saved on this phone before signing in.
  static UserPrefs? read(String? uid) {
    if (_sp == null) return null;
    final raw = (uid != null ? _sp!.getString(_key(uid)) : null) ?? _sp!.getString(_key('device'));
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return UserPrefs(
        city: m['city'] as String?,
        interests: (m['interests'] as List?)?.cast<String>() ?? const [],
        setupDone: m['setup_done'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String uid, UserPrefs p) async {
    _sp ??= await SharedPreferences.getInstance();
    await _sp!.setString(_key(uid), jsonEncode(p.toJson()));
  }

  /// If the server copy is missing but this phone has one, upload it.
  static Future<void> syncIfNeeded() async {
    final user = SupabaseService.auth.currentUser;
    if (user == null || UserPrefs.fromUser(user).setupDone) return;
    final local = read(user.id);
    if (local == null || local.city == null) return;
    await _pushRemote(local.city!, local.interests);
  }
}

Future<void> _pushRemote(String city, List<String> interests) async {
  await SupabaseService.auth
      .updateUser(UserAttributes(data: {'city': city, 'interests': interests, 'setup_done': true}))
      .timeout(const Duration(seconds: 12));
}

final userPrefsProvider = Provider<UserPrefs>((ref) {
  ref.watch(authStateProvider); // refresh when the account changes
  return UserPrefs.current;
});

/// Saves the setup choices. The on-device copy is written first and always
/// succeeds; the account copy is best effort and retried on the next start.
Future<void> saveUserPrefs({required String city, required List<String> interests}) async {
  final id = SupabaseService.currentUserId;
  final local = UserPrefs(city: city, interests: interests, setupDone: true);
  // The language follows the chosen zone (Casablanca → French) unless the
  // person picked one themselves.
  unawaited(followZoneLang(cityByName(city)?.country));
  // Always kept on the phone, so the choice sticks even without a session.
  await PrefsStore.write('device', local);
  if (id != null) await PrefsStore.write(id, local);
  try {
    await _pushRemote(city, interests);
  } catch (e) {
    debugPrint('saveUserPrefs: account metadata not saved yet: $e');
  }
  if (id != null) {
    try {
      await SupabaseService.client.from('profiles').update({'preferred_categories': interests}).eq('id', id);
    } catch (_) {}
    // City/state power the City and State packages (columns added in migration 005).
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'city': city, 'state': cityByName(city)?.state}).eq('id', id);
    } catch (_) {}
  }
}
