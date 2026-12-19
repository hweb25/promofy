import 'dart:typed_data';
import 'supabase_service.dart';
import 'package:promofy/config/i18n.dart';

/// Event types written to `analytics_events`, in funnel order.
const kFunnelEvents = <String>[
  'notification_sent',
  'notification_opened',
  'promotion_viewed',
  'offer_claimed',
  'offer_redeemed',
];

class AnalyticsEvent {
  final String type;
  final String? promotionId;
  final DateTime createdAt;
  AnalyticsEvent(this.type, this.promotionId, this.createdAt);
}

class BusinessRedemption {
  final String id;
  final String code;
  /// Store the coupon belongs to; an owner can scan codes from any of theirs.
  final String businessId;
  final String? businessName;
  final String status; // claimed | redeemed | expired
  final DateTime claimedAt;
  final DateTime? redeemedAt;
  final DateTime expiresAt;
  final String promotionTitle;
  final String customerName;
  final String? customerAvatarUrl;

  BusinessRedemption({
    required this.id,
    required this.code,
    this.businessId = '',
    this.businessName,
    required this.status,
    required this.claimedAt,
    required this.redeemedAt,
    required this.expiresAt,
    required this.promotionTitle,
    required this.customerName,
    this.customerAvatarUrl,
  });

  /// Status after taking the expiry time into account.
  String get effectiveStatus =>
      status == 'claimed' && expiresAt.isBefore(DateTime.now()) ? 'expired' : status;

  factory BusinessRedemption.fromJson(Map<String, dynamic> j) {
    final promo = j['promotions'] as Map<String, dynamic>?;
    final profile = j['profiles'] as Map<String, dynamic>?; // older rows / API shape
    final store = j['businesses'] as Map<String, dynamic>?;
    return BusinessRedemption(
      id: j['id'],
      code: j['redemption_code'] ?? '',
      businessId: j['business_id'] as String? ?? '',
      businessName: store?['name'] as String?,
      status: j['status'] ?? 'claimed',
      claimedAt: DateTime.parse(j['claimed_at']).toLocal(),
      redeemedAt: j['redeemed_at'] == null ? null : DateTime.parse(j['redeemed_at']).toLocal(),
      expiresAt: DateTime.parse(j['expires_at']).toLocal(),
      promotionTitle: promo?['title'] ?? tr('Promoción'),
      customerName: [j['customer_name'], profile?['full_name']]
              .whereType<String>()
              .map((s) => s.trim())
              .firstWhere((s) => s.isNotEmpty, orElse: () => tr('Cliente Promofy')),
      customerAvatarUrl: j['customer_avatar_url'] as String?,
    );
  }
}

/// What redemption_customer() (migration 009) tells the business about the
/// person redeeming: short name and photo from their account, join date and
/// earlier visits to this business.
class CustomerCard {
  final String? name;
  final String? avatarUrl;
  final DateTime? memberSince;
  final int previousVisits;
  /// "DD/MM", only sent for birthday coupons, so staff can check the date.
  final String? birthday;
  /// Promofy level 1..5 (migration 023), to recognise the best customers.
  final int? level;
  CustomerCard({this.name, this.avatarUrl, this.memberSince, this.previousVisits = 0, this.birthday, this.level});

  CustomerCard withLevel(int? l) => CustomerCard(
      name: name, avatarUrl: avatarUrl, memberSince: memberSince, previousVisits: previousVisits, birthday: birthday, level: l);

  factory CustomerCard.fromJson(Map<String, dynamic> j) => CustomerCard(
        name: (j['name'] as String?)?.trim().isNotEmpty == true ? (j['name'] as String).trim() : null,
        avatarUrl: j['avatar_url'] as String?,
        memberSince: j['member_since'] == null ? null : DateTime.tryParse(j['member_since'].toString())?.toLocal(),
        previousVisits: (j['previous_visits'] as num?)?.toInt() ?? 0,
        birthday: (j['birthday'] as String?)?.trim().isNotEmpty == true ? (j['birthday'] as String).trim() : null,
      );
}

/// Day-bucketed event counts for charts.
class DailySeries {
  final List<DateTime> days;
  final Map<String, List<int>> series;
  DailySeries(this.days, this.series);

  int total(String type) => (series[type] ?? const []).fold(0, (a, b) => a + b);

  /// % change between the second and first half of a series (null if no data).
  int? trend(String type) {
    final v = series[type];
    if (v == null || v.length < 2) return null;
    final mid = v.length ~/ 2;
    final a = v.sublist(0, mid).fold<int>(0, (s, x) => s + x);
    final b = v.sublist(mid).fold<int>(0, (s, x) => s + x);
    if (a == 0) return b > 0 ? 100 : null;
    return (((b - a) / a) * 100).round();
  }

  static DailySeries fromEvents(List<AnalyticsEvent> events, int days) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day).subtract(Duration(days: days - 1));
    final list = List.generate(days, (i) => start.add(Duration(days: i)));
    final series = {for (final t in kFunnelEvents) t: List<int>.filled(days, 0)};
    for (final e in events) {
      final local = e.createdAt.toLocal();
      final d = DateTime(local.year, local.month, local.day);
      final i = d.difference(start).inDays;
      if (i < 0 || i >= days) continue;
      series[e.type]?[i]++;
    }
    return DailySeries(list, series);
  }
}

class InsightsService {
  final _client = SupabaseService.client;

  Future<List<AnalyticsEvent>> fetchEvents(String businessId, int days) async {
    final now = DateTime.now();
    final since = DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));
    const pageSize = 1000;
    final out = <AnalyticsEvent>[];
    for (var page = 0; page < 20; page++) {
      final rows = await _client
          .from('analytics_events')
          .select('event_type, promotion_id, created_at')
          .eq('business_id', businessId)
          .gte('created_at', since.toUtc().toIso8601String())
          .order('created_at', ascending: true)
          .range(page * pageSize, page * pageSize + pageSize - 1);
      final list = (rows as List).cast<Map<String, dynamic>>();
      out.addAll(list.map((r) => AnalyticsEvent(
            r['event_type'] as String,
            r['promotion_id'] as String?,
            DateTime.parse(r['created_at'] as String),
          )));
      if (list.length < pageSize) break;
    }
    return out;
  }

  static final _redemptionSelect = '*, promotions(title)';

  Future<List<BusinessRedemption>> fetchRedemptions(String businessId, {int limit = 20}) async {
    final rows = await _client
        .from('redemptions')
        .select(_redemptionSelect)
        .eq('business_id', businessId)
        .order('claimed_at', ascending: false)
        .limit(limit);
    return (rows as List).map((r) => BusinessRedemption.fromJson(r as Map<String, dynamic>)).toList();
  }

  /// Finds a coupon code in any store the signed-in owner has, not only the
  /// one picked in the app, so one account can scan for all its stores.
  Future<BusinessRedemption?> lookupCode(String code) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return null;
    final row = await _client
        .from('redemptions')
        .select('$_redemptionSelect, businesses!inner(name, owner_id)')
        .eq('businesses.owner_id', uid)
        .eq('redemption_code', code)
        .maybeSingle();
    return row == null ? null : BusinessRedemption.fromJson(row);
  }

  /// The customer card for a coupon being validated, or null if the
  /// database doesn't have migration 009 yet or the coupon isn't ours.
  Future<CustomerCard?> customerCard(String redemptionId) async {
    try {
      final res = await _client.rpc('redemption_customer', params: {'p_redemption_id': redemptionId});
      if (res is Map) {
        final card = CustomerCard.fromJson(Map<String, dynamic>.from(res));
        try {
          final l = await _client.rpc('redemption_customer_level', params: {'p_redemption_id': redemptionId});
          if (l is num) return card.withLevel(l.toInt());
        } catch (_) {
          // Before migration 023.
        }
        return card;
      }
    } catch (_) {}
    return null;
  }

  /// Uploads a promotion image to the same bucket the app already uses for logos.
  Future<String> uploadPromoImage(String businessId, Uint8List bytes, String ext, String mime) async {
    final path = 'businesses/$businessId/promo_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage.from('business-assets').uploadBinary(path, bytes);
    return _client.storage.from('business-assets').getPublicUrl(path);
  }
}

/// QR payload from `claim_promotion` is JSON ({"code": "..."}); fall back to the raw text.
String extractRedemptionCode(String raw) {
  final m = RegExp(r'"code"\s*:\s*"([A-Za-z0-9]+)"').firstMatch(raw);
  if (m != null) return m.group(1)!.toUpperCase();
  return raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
}
