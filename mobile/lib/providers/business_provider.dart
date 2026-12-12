import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/business_service.dart';
import '../services/supabase_service.dart';
import '../models/business.dart';

final businessServiceProvider = Provider<BusinessService>((ref) => BusinessService());

// All of the owner's stores, newest first.
final myBusinessesProvider = FutureProvider<List<Business>>((ref) async {
  return ref.read(businessServiceProvider).getMyBusinesses();
});

// The store picked in "Tus locales" this session (null = the one saved on
// this phone, else the newest).
final activeBusinessIdProvider = StateProvider<String?>((ref) => null);

String _activeKey(String uid) => 'active_business_$uid';

// The store the business side works with: home, promotions, scanner, stats.
// Reads the list itself, so invalidating this provider always refetches.
final myBusinessProvider = FutureProvider<Business?>((ref) async {
  final picked = ref.watch(activeBusinessIdProvider);
  final list = await ref.read(businessServiceProvider).getMyBusinesses();
  if (list.isEmpty) return null;
  var id = picked;
  final uid = SupabaseService.currentUserId;
  if (id == null && uid != null) {
    id = (await SharedPreferences.getInstance()).getString(_activeKey(uid));
  }
  return list.firstWhere((b) => b.id == id, orElse: () => list.first);
});

/// Switch the business side to another store and remember it on this phone.
Future<void> setActiveBusiness(WidgetRef ref, String businessId) async {
  final uid = SupabaseService.currentUserId;
  if (uid != null) {
    await (await SharedPreferences.getInstance()).setString(_activeKey(uid), businessId);
  }
  ref.read(activeBusinessIdProvider.notifier).state = businessId;
  ref.invalidate(myBusinessProvider);
}

/// Reload the store list and the active store after a change.
void refreshBusinesses(WidgetRef ref) {
  ref.invalidate(myBusinessesProvider);
  ref.invalidate(myBusinessProvider);
}

// Business analytics
final businessAnalyticsProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, businessId) async {
  final service = ref.read(businessServiceProvider);
  return await service.getAnalytics(businessId);
});
