import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/es.dart';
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

  static UserPrefs get current => fromUser(SupabaseService.auth.currentUser);
}

final userPrefsProvider = Provider<UserPrefs>((ref) {
  ref.watch(authStateProvider); // refresh when the account changes
  return UserPrefs.current;
});

Future<void> saveUserPrefs({required String city, required List<String> interests}) async {
  await SupabaseService.auth.updateUser(UserAttributes(data: {
    'city': city,
    'interests': interests,
    'setup_done': true,
  }));
  final id = SupabaseService.currentUserId;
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
