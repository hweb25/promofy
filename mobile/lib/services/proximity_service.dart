import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'deal_alerts.dart';
import 'supabase_service.dart';

class ProximityService {
  static final ProximityService _instance = ProximityService._internal();
  factory ProximityService() => _instance;
  ProximityService._internal();

  StreamSubscription<Position>? _positionSubscription;
  bool _isRunning = false;

  /// Start monitoring location and checking for nearby promotions
  Future<void> startMonitoring() async {
    if (_isRunning) return;

    try {
      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('ProximityService: Location permission denied');
        return;
      }

      _isRunning = true;
      debugPrint('ProximityService: Started monitoring');

      // Check immediately on start
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        await _checkNearbyPromotions(position);
      } catch (e) {
        debugPrint('ProximityService: Initial check error: $e');
      }

      // Then listen for location changes (every 100m movement)
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          distanceFilter: 100, // trigger every 100 meters
        ),
      ).listen(
        (Position position) {
          _checkNearbyPromotions(position);
        },
        onError: (e) {
          debugPrint('ProximityService: Stream error: $e');
        },
      );
    } catch (e) {
      debugPrint('ProximityService: Start error: $e');
    }
  }

  /// Stop monitoring
  void stopMonitoring() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _isRunning = false;
    debugPrint('ProximityService: Stopped monitoring');
  }

  /// Check for nearby promotions and send notifications
  Future<void> _checkNearbyPromotions(Position position) async {
    try {
      // Remember where this phone is, so new deals nearby can be pushed
      // even after the app is closed. Ignored if not signed in.
      if (SupabaseService.currentUserId != null) {
        SupabaseService.client.rpc('update_my_location', params: {
          'lat': position.latitude,
          'lng': position.longitude,
        }).catchError((_) => null);
      }

      // New deals only: each deal is announced once, a few a day at most.
      await DealSeen.rememberPlace(position.latitude, position.longitude);
      await announceNearbyDeals(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('ProximityService: Check error: $e');
    }
  }
}
