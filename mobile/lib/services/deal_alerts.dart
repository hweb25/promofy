import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../config/es.dart';
import '../config/i18n.dart';
import '../models/promotion.dart';
import 'notification_service.dart';
import 'supabase_service.dart';

/// Remembers which deals were already announced, so a deal is announced once
/// (not on every app open, not again the next day), and caps how many alerts
/// a person gets per day. Shared by the in-app check, the hourly background
/// check and server pushes.
class DealSeen {
  static const _key = 'deal_alerts_seen'; // {promotionId: epoch ms}
  static const _dayKey = 'deal_alerts_day'; // "2026-12-18:3"
  static const maxPerDay = 4;
  static const maxPerCheck = 2;

  static Future<Map<String, int>> _read(SharedPreferences sp) async {
    await sp.reload(); // the other isolate may have written
    if (!sp.containsKey(_key)) {
      // Deals the previous version already announced: don't repeat them.
      final now = DateTime.now().millisecondsSinceEpoch;
      return {for (final id in sp.getStringList('notified_promotions') ?? const <String>[]) id: now};
    }
    try {
      final m = jsonDecode(sp.getString(_key) ?? '{}') as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  static Future<bool> seen(String id) async {
    final sp = await SharedPreferences.getInstance();
    return (await _read(sp)).containsKey(id);
  }

  static Future<void> mark(String id) async {
    final sp = await SharedPreferences.getInstance();
    final m = await _read(sp);
    final now = DateTime.now().millisecondsSinceEpoch;
    m[id] = now;
    // Forget deals announced more than 60 days ago (they have ended).
    m.removeWhere((_, t) => now - t > const Duration(days: 60).inMilliseconds);
    await sp.setString(_key, jsonEncode(m));
  }

  static String _today() => DateTime.now().toIso8601String().substring(0, 10);

  /// How many more alerts may be shown today.
  static Future<int> leftToday() async {
    final sp = await SharedPreferences.getInstance();
    await sp.reload();
    final parts = (sp.getString(_dayKey) ?? '').split(':');
    final used = parts.length == 2 && parts[0] == _today() ? int.tryParse(parts[1]) ?? 0 : 0;
    return (maxPerDay - used).clamp(0, maxPerDay);
  }

  static Future<void> countOne() async {
    final sp = await SharedPreferences.getInstance();
    await sp.reload();
    final parts = (sp.getString(_dayKey) ?? '').split(':');
    final used = parts.length == 2 && parts[0] == _today() ? int.tryParse(parts[1]) ?? 0 : 0;
    await sp.setString(_dayKey, '${_today()}:${used + 1}');
  }

  /// Where to look for deals when the app is closed: the last place the app
  /// saw the phone, else the chosen city.
  static Future<void> rememberPlace(double lat, double lng) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setDouble('deal_alerts_lat', lat);
    await sp.setDouble('deal_alerts_lng', lng);
  }

  static Future<({double lat, double lng})?> place() async {
    final sp = await SharedPreferences.getInstance();
    await sp.reload();
    final lat = sp.getDouble('deal_alerts_lat'), lng = sp.getDouble('deal_alerts_lng');
    if (lat != null && lng != null) return (lat: lat, lng: lng);
    for (final key in sp.getKeys().where((k) => k.startsWith('user_prefs_'))) {
      try {
        final city = cityByName((jsonDecode(sp.getString(key)!) as Map)['city'] as String?);
        if (city != null) return (lat: city.lat, lng: city.lng);
      } catch (_) {}
    }
    return null;
  }
}

/// Announces nearby deals that were never announced, within the daily cap.
/// Returns how many alerts it showed.
Future<int> announceNearbyDeals(double lat, double lng, {double radius = 15000}) async {
  var left = await DealSeen.leftToday();
  if (left == 0) return 0;
  final rows = await SupabaseService.client.rpc('get_nearby_promotions', params: {
    'user_lat': lat,
    'user_lng': lng,
    'radius_meters': radius,
  }) as List;
  var shown = 0;
  for (final row in rows) {
    if (shown >= DealSeen.maxPerCheck || left == 0) break;
    final promo = Map<String, dynamic>.from(row as Map);
    final id = promo['promotion_id']?.toString();
    if (id == null) continue;
    final distance = (promo['distance_meters'] as num?)?.toDouble() ?? 0;
    final fence = (promo['geofence_radius'] as num?)?.toDouble() ?? radius;
    if (distance > fence || await DealSeen.seen(id)) continue;
    final label = Promotion.fromJson(promo).discountLabel;
    await DealSeen.mark(id); // before showing: never twice, even if it fails
    await NotificationService().showPromotionNotification(
      title: tr('{0} en {1}', [label, promo['business_name']]),
      body: tr('{0} · a {1}. Toca para canjear.', [promo['title'], Es.distance(distance)]),
      promotionId: id,
      imageUrl: promo['image_url']?.toString(),
      logoUrl: promo['business_logo']?.toString(),
      businessName: promo['business_name']?.toString(),
      discountLabel: label,
    );
    await DealSeen.countOne();
    shown++;
    left--;
  }
  return shown;
}

const _task = 'promofy-nearby-deals';

/// Runs in the background (Android, about every hour, even with the app
/// closed): looks for new deals where the phone was last seen, or in the
/// chosen city. No location is read in the background.
@pragma('vm:entry-point')
void dealAlertsDispatcher() {
  Workmanager().executeTask((task, _) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      DartPluginRegistrant.ensureInitialized();
      await initAppLang();
      await SupabaseService.initialize();
      final p = await DealSeen.place();
      if (p != null) await announceNearbyDeals(p.lat, p.lng);
    } catch (e) {
      debugPrint('deal alerts: $e');
    }
    return true;
  });
}

/// Schedules the hourly background check (once; kept across restarts).
Future<void> scheduleDealAlerts() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await Workmanager().initialize(dealAlertsDispatcher);
    await Workmanager().registerPeriodicTask(
      _task,
      _task,
      frequency: const Duration(hours: 1),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } catch (e) {
    debugPrint('deal alerts schedule: $e');
  }
}
