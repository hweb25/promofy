import 'dart:async';
import '../config/i18n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/promotion_service.dart';
import '../services/location_service.dart';
import '../models/promotion.dart';
import '../models/redemption.dart';
import 'package:geolocator/geolocator.dart';
import 'prefs_provider.dart';

final promotionServiceProvider = Provider<PromotionService>((ref) => PromotionService());
final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

// Every nearby promotion around the user (or their city), whatever the
// category. Invalidate this one to refresh the deals.
final nearbyAllPromotionsProvider = FutureProvider<List<Promotion>>((ref) async {
  final locationService = ref.read(locationServiceProvider);
  final promotionService = ref.read(promotionServiceProvider);
  final prefs = ref.watch(userPrefsProvider);
  final city = prefs.cityInfo;

  final position = await locationService.getCurrentPosition();
  // No city chosen yet: the language follows where the phone is (Morocco →
  // French), unless the person picked a language themselves.
  if (city == null && position != null) {
    unawaited(followZoneLang(countryAt(position.latitude, position.longitude)));
  }

  // Use the phone's position when it's in the chosen city; otherwise show
  // the chosen city's deals (e.g. planning a visit, or GPS is off).
  double lat, lng;
  int radius = 5000;
  if (position != null &&
      (city == null ||
          Geolocator.distanceBetween(position.latitude, position.longitude, city.lat, city.lng) < 60000)) {
    lat = position.latitude;
    lng = position.longitude;
  } else if (city != null) {
    lat = city.lat;
    lng = city.lng;
    radius = city.radiusMeters;
  } else {
    return [];
  }

  return promotionService.getNearbyPromotions(
    latitude: lat,
    longitude: lng,
    radiusMeters: radius,
  );
});

// Nearby promotions, only in the user's interests and around their city.
final nearbyPromotionsProvider = FutureProvider<List<Promotion>>((ref) async {
  final interests = ref.watch(userPrefsProvider.select((p) => p.interests));
  final all = await ref.watch(nearbyAllPromotionsProvider.future);
  if (interests.isEmpty) return all;
  return all.where((p) => interests.contains(p.businessCategory)).toList();
});

// Single promotion
final promotionDetailProvider = FutureProvider.family<Promotion, String>((ref, id) async {
  final service = ref.read(promotionServiceProvider);
  return await service.getPromotion(id);
});

// My redemptions
final myRedemptionsProvider = FutureProvider<List<Redemption>>((ref) async {
  final service = ref.read(promotionServiceProvider);
  return await service.getMyRedemptions();
});

// Business promotions
final businessPromotionsProvider = FutureProvider.family<List<Promotion>, String>((ref, businessId) async {
  final service = ref.read(promotionServiceProvider);
  return await service.getBusinessPromotions(businessId);
});
