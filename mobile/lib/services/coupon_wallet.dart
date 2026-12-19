import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import 'supabase_service.dart';
import 'package:promofy/config/i18n.dart';

/// A claimed deal, kept on the phone so it can be shown at the business
/// even without internet.
class SavedCoupon {
  final String id;
  final String promotionId;
  final String code;
  final String businessName;
  final String? logoUrl;
  final String title;
  final String discountLabel;
  final String? imageUrl;
  final String? savedLabel;
  final DateTime claimedAt;
  final DateTime expiresAt;
  final String status; // claimed | redeemed | expired
  final DateTime? redeemedAt;

  const SavedCoupon({
    required this.id,
    required this.promotionId,
    required this.code,
    required this.businessName,
    this.logoUrl,
    required this.title,
    required this.discountLabel,
    this.imageUrl,
    this.savedLabel,
    required this.claimedAt,
    required this.expiresAt,
    this.status = 'claimed',
    this.redeemedAt,
  });

  bool get isRedeemed => status == 'redeemed';
  bool get isExpired => !isRedeemed && (status == 'expired' || DateTime.now().isAfter(expiresAt));
  bool get isActive => !isRedeemed && !isExpired;
  Duration get remaining => expiresAt.difference(DateTime.now());

  /// What goes in the QR: just the code. Small, easy to scan from a screen,
  /// a screenshot or paper, and read by every scanner version.
  String get qrData => code;

  SavedCoupon copyWith({String? status, DateTime? redeemedAt, DateTime? expiresAt}) => SavedCoupon(
        id: id,
        promotionId: promotionId,
        code: code,
        businessName: businessName,
        logoUrl: logoUrl,
        title: title,
        discountLabel: discountLabel,
        imageUrl: imageUrl,
        savedLabel: savedLabel,
        claimedAt: claimedAt,
        expiresAt: expiresAt ?? this.expiresAt,
        status: status ?? this.status,
        redeemedAt: redeemedAt ?? this.redeemedAt,
      );

  /// From a `redemptions` row joined with `promotions(...)` and `businesses(...)`.
  static SavedCoupon fromRow(Map<String, dynamic> r) {
    final promo = r['promotions'] as Map<String, dynamic>?;
    final biz = r['businesses'] as Map<String, dynamic>?;
    return SavedCoupon(
      id: r['id'].toString(),
      promotionId: r['promotion_id']?.toString() ?? '',
      code: (r['redemption_code'] ?? '').toString().toUpperCase(),
      businessName: biz?['name']?.toString() ?? tr('Negocio'),
      logoUrl: _nonEmpty(biz?['logo_url']),
      title: promo?['title']?.toString() ?? tr('Oferta'),
      discountLabel: discountLabelFor(promo),
      imageUrl: _nonEmpty(promo?['image_url']),
      savedLabel: savedLabelFor(promo),
      claimedAt: DateTime.tryParse(r['claimed_at']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
      expiresAt: DateTime.tryParse(r['expires_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now().add(const Duration(minutes: 30)),
      status: r['status']?.toString() ?? 'claimed',
      redeemedAt: DateTime.tryParse(r['redeemed_at']?.toString() ?? '')?.toLocal(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'promotion_id': promotionId,
        'code': code,
        'business_name': businessName,
        'logo_url': logoUrl,
        'title': title,
        'discount_label': discountLabel,
        'image_url': imageUrl,
        'saved_label': savedLabel,
        'claimed_at': claimedAt.toIso8601String(),
        'expires_at': expiresAt.toIso8601String(),
        'status': status,
        'redeemed_at': redeemedAt?.toIso8601String(),
      };

  static SavedCoupon fromJson(Map<String, dynamic> m) => SavedCoupon(
        id: m['id'],
        promotionId: m['promotion_id'] ?? '',
        code: m['code'] ?? '',
        businessName: m['business_name'] ?? tr('Negocio'),
        logoUrl: m['logo_url'],
        title: m['title'] ?? tr('Oferta'),
        discountLabel: m['discount_label'] ?? tr('Oferta'),
        imageUrl: m['image_url'],
        savedLabel: m['saved_label'],
        claimedAt: DateTime.parse(m['claimed_at']),
        expiresAt: DateTime.parse(m['expires_at']),
        status: m['status'] ?? 'claimed',
        redeemedAt: m['redeemed_at'] != null ? DateTime.tryParse(m['redeemed_at']) : null,
      );

  static String? _nonEmpty(dynamic v) {
    final s = v?.toString();
    return s == null || s.isEmpty ? null : s;
  }
}

final couponSelect =
    '*, promotions(title, description, discount_type, discount_value, original_price, image_url), businesses(name, logo_url)';

String discountLabelFor(Map<String, dynamic>? promo) {
  if (promo == null) return tr('Oferta');
  final val = (promo['discount_value'] as num?)?.round();
  switch (promo['discount_type']) {
    case 'percentage':
      return '-$val%';
    case 'bogo':
      return '2×1';
    case 'fixed':
      return '-\$$val';
    case 'free_item':
      return tr('GRATIS');
    case 'three_for_two':
      return '3×2';
    case 'birthday':
      return tr('CUMPLE');
    default:
      return tr('Oferta');
  }
}

String? savedLabelFor(Map<String, dynamic>? promo) {
  if (promo == null) return null;
  final orig = (promo['original_price'] as num?)?.toDouble();
  if (orig == null) return null;
  final val = (promo['discount_value'] as num?)?.toDouble();
  double? saved;
  switch (promo['discount_type']) {
    case 'percentage':
      if (val != null) saved = orig * val / 100;
      break;
    case 'fixed':
      saved = val;
      break;
    case 'free_item':
      saved = orig;
      break;
    case 'birthday':
      saved = val == null ? orig : orig * val / 100;
      break;
  }
  if (saved == null || saved <= 0) return null;
  return saved == saved.roundToDouble() ? '\$${saved.round()}' : '\$${saved.toStringAsFixed(2)}';
}

/// Claim errors in Spanish (older servers answer in English).
String claimErrorEs(String err) {
  final e = err.toLowerCase();
  if (e.contains('not found') || e.contains('inactive')) return tr('Esta oferta ya no está disponible.');
  if (e.contains('fully redeemed')) return tr('Esta oferta se agotó.');
  if (e.contains('already claimed')) return tr('Ya usaste esta oferta.');
  if (e.contains('level_required')) {
    return tr('Esta oferta es exclusiva para clientes de un nivel más alto. Sigue usando Promofy para desbloquearla.');
  }
  if (err.isEmpty) return tr('No pudimos canjear esta oferta.');
  return err;
}

/// "Vence en 12 días", "Vence en 3 h", "Vence en 14 min".
String expiryLabel(SavedCoupon c) {
  if (c.isRedeemed) {
    final d = c.redeemedAt;
    return d == null ? tr('Usado') : tr('Usado el {0}', [DateFormat('d MMM', dateLocale).format(d)]);
  }
  if (c.isExpired) return tr('Venció el {0}', [DateFormat('d MMM', dateLocale).format(c.expiresAt)]);
  final r = c.remaining;
  if (r.inDays >= 2) return tr('Vence en {0} días', [r.inDays]);
  if (r.inDays == 1) return tr('Vence mañana');
  if (r.inHours >= 1) return tr('Vence en {0} h', [r.inHours]);
  if (r.inMinutes >= 1) return tr('Vence en {0} min', [r.inMinutes]);
  return tr('Vence en menos de un minuto');
}

/// "Válido hasta el 9 ene 2027 · 15:47"
String validUntilLabel(DateTime d) =>
    tr('Válido hasta el {0} · {1}', [DateFormat('d MMM y', dateLocale).format(d), DateFormat('HH:mm').format(d)]);

/// Coupons of the signed-in user, stored on the phone and synced with the server.
class CouponWallet extends StateNotifier<List<SavedCoupon>> {
  final String? uid;
  SharedPreferences? _sp;
  bool _syncing = false;
  final _ready = Completer<void>();

  /// Completes once the coupons saved on the phone are loaded.
  Future<void> get ready => _ready.future;

  CouponWallet(this.uid) : super(const []) {
    _load();
  }

  String get _key => 'coupons_${uid ?? 'anon'}';

  Future<void> _load() async {
    _sp = await SharedPreferences.getInstance();
    final raw = _sp!.getString(_key);
    if (raw != null) {
      try {
        final list = (jsonDecode(raw) as List)
            .map((e) => SavedCoupon.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (mounted) state = _sorted(list);
      } catch (_) {}
    }
    if (!_ready.isCompleted) _ready.complete();
    unawaited(sync());
  }

  Future<void> _save() async {
    _sp ??= await SharedPreferences.getInstance();
    await _sp!.setString(_key, jsonEncode(state.map((c) => c.toJson()).toList()));
  }

  static List<SavedCoupon> _sorted(List<SavedCoupon> list) {
    final l = [...list];
    l.sort((a, b) {
      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
      if (a.isActive) return a.expiresAt.compareTo(b.expiresAt);
      return b.claimedAt.compareTo(a.claimedAt);
    });
    return l;
  }

  SavedCoupon? byId(String id) {
    for (final c in state) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// An unused, unexpired coupon for this deal, if the user already has one.
  SavedCoupon? activeFor(String promotionId) {
    for (final c in state) {
      if (c.promotionId == promotionId && c.isActive) return c;
    }
    return null;
  }

  Future<void> upsert(SavedCoupon c) async {
    state = _sorted([...state.where((x) => x.id != c.id), c]);
    await _save();
  }

  Future<void> markRedeemed(String id) async {
    final c = byId(id);
    if (c == null || c.isRedeemed) return;
    await upsert(c.copyWith(status: 'redeemed', redeemedAt: DateTime.now()));
  }

  Future<void> remove(String id) async {
    state = state.where((c) => c.id != id).toList();
    await _save();
  }

  /// Pull the user's coupons from the server (also brings ones claimed on
  /// another phone). Offline it simply keeps what's on the phone.
  Future<void> sync() async {
    if (uid == null || _syncing) return;
    _syncing = true;
    try {
      final rows = await SupabaseService.client
          .from('redemptions')
          .select(couponSelect)
          .eq('consumer_id', uid!)
          .order('claimed_at', ascending: false)
          .limit(100)
          .timeout(const Duration(seconds: 12));
      final remote = {
        for (final r in (rows as List)) r['id'].toString(): SavedCoupon.fromRow(Map<String, dynamic>.from(r)),
      };
      // Server is the source of truth; keep local ones it doesn't know yet.
      final merged = <SavedCoupon>[
        ...remote.values,
        ...state.where((c) => !remote.containsKey(c.id)),
      ];
      if (mounted) {
        state = _sorted(merged);
        await _save();
      }
    } catch (_) {
      // Offline or server hiccup: the saved copies are still here.
    } finally {
      _syncing = false;
    }
  }
}

final couponWalletProvider = StateNotifierProvider<CouponWallet, List<SavedCoupon>>((ref) {
  final uid = ref.watch(currentUserProvider)?.id;
  return CouponWallet(uid);
});
