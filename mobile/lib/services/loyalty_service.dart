import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import '../providers/auth_provider.dart';
import 'supabase_service.dart';
import 'package:promofy/config/i18n.dart';

/// Stamp card (migration 019). A business sets how many stamps fill the card
/// and the reward; customers get a stamp when a coupon is validated or the
/// business scans their own QR, and a reward code when the card is full.

DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
int _int(dynamic v, [int d = 0]) => (v as num?)?.toInt() ?? d;

class LoyaltyProgram {
  final String businessId;
  final bool active;
  final int stampsRequired;
  final String rewardTitle;
  final String? rewardDescription;
  final int rewardValidDays;

  const LoyaltyProgram({
    required this.businessId,
    this.active = true,
    this.stampsRequired = 8,
    this.rewardTitle = '',
    this.rewardDescription,
    this.rewardValidDays = 30,
  });

  factory LoyaltyProgram.fromJson(Map<String, dynamic> j) => LoyaltyProgram(
        businessId: j['business_id'] as String,
        active: j['active'] as bool? ?? true,
        stampsRequired: _int(j['stamps_required'], 8),
        rewardTitle: (j['reward_title'] as String?) ?? '',
        rewardDescription: j['reward_description'] as String?,
        rewardValidDays: _int(j['reward_valid_days'], 30),
      );

  Map<String, dynamic> toRow() => {
        'business_id': businessId,
        'active': active,
        'stamps_required': stampsRequired,
        'reward_title': rewardTitle.trim(),
        'reward_description': (rewardDescription?.trim().isEmpty ?? true) ? null : rewardDescription!.trim(),
        'reward_valid_days': rewardValidDays,
      };

  LoyaltyProgram copyWith({bool? active, int? stampsRequired, String? rewardTitle, String? rewardDescription, int? rewardValidDays}) =>
      LoyaltyProgram(
        businessId: businessId,
        active: active ?? this.active,
        stampsRequired: stampsRequired ?? this.stampsRequired,
        rewardTitle: rewardTitle ?? this.rewardTitle,
        rewardDescription: rewardDescription ?? this.rewardDescription,
        rewardValidDays: rewardValidDays ?? this.rewardValidDays,
      );
}

class LoyaltyReward {
  final String id;
  final String code;
  final String title;
  final String? description;
  final String status; // available | redeemed | expired
  final DateTime? expiresAt;
  final DateTime? redeemedAt;
  final String? businessId;
  final String? businessName;

  const LoyaltyReward({
    required this.id,
    required this.code,
    required this.title,
    this.description,
    this.status = 'available',
    this.expiresAt,
    this.redeemedAt,
    this.businessId,
    this.businessName,
  });

  bool get usable => status == 'available' && (expiresAt == null || expiresAt!.isAfter(DateTime.now()));

  factory LoyaltyReward.fromJson(Map<String, dynamic> j, {String? businessId, String? businessName}) => LoyaltyReward(
        id: j['id'] as String,
        code: j['code'] as String,
        title: (j['title'] as String?) ?? tr('Premio'),
        description: j['description'] as String?,
        status: (j['status'] as String?) ?? 'available',
        expiresAt: _date(j['expires_at']),
        redeemedAt: _date(j['redeemed_at']),
        businessId: (j['business_id'] as String?) ?? businessId,
        businessName: (j['business_name'] as String?) ?? businessName,
      );
}

/// One of the customer's cards, as my_loyalty_cards() returns it.
class LoyaltyCard {
  final String businessId;
  final String businessName;
  final String? logoUrl;
  final bool active;
  final int stamps;
  final int required;
  final String rewardTitle;
  final String? rewardDescription;
  final int totalStamps;
  final DateTime? lastStampAt;
  final List<LoyaltyReward> rewards;

  const LoyaltyCard({
    required this.businessId,
    required this.businessName,
    this.logoUrl,
    this.active = true,
    this.stamps = 0,
    this.required = 8,
    this.rewardTitle = '',
    this.rewardDescription,
    this.totalStamps = 0,
    this.lastStampAt,
    this.rewards = const [],
  });

  int get left => (required - stamps).clamp(0, required);

  factory LoyaltyCard.fromJson(Map<String, dynamic> j) {
    final name = (j['business_name'] as String?) ?? tr('Negocio');
    final id = j['business_id'] as String;
    return LoyaltyCard(
      businessId: id,
      businessName: name,
      logoUrl: j['logo_url'] as String?,
      active: j['active'] as bool? ?? false,
      stamps: _int(j['stamps']),
      required: _int(j['required'], 8),
      rewardTitle: (j['reward_title'] as String?) ?? '',
      rewardDescription: j['reward_description'] as String?,
      totalStamps: _int(j['total_stamps']),
      lastStampAt: _date(j['last_stamp_at']),
      rewards: ((j['rewards'] as List?) ?? const [])
          .map((r) => LoyaltyReward.fromJson(Map<String, dynamic>.from(r as Map), businessId: id, businessName: name))
          .toList(),
    );
  }
}

/// What a stamp did (validate_redemption's and scan_code's `loyalty`).
class StampOutcome {
  final bool stamped;
  final String? reason; // no_program | too_soon
  final int stamps;
  final int required;
  final DateTime? nextAt;
  final String? rewardTitle;
  final LoyaltyReward? reward;

  const StampOutcome({required this.stamped, this.reason, this.stamps = 0, this.required = 0, this.nextAt, this.rewardTitle, this.reward});

  static StampOutcome? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final j = Map<String, dynamic>.from(raw);
    final rw = j['reward'];
    return StampOutcome(
      stamped: j['stamped'] == true,
      reason: j['reason'] as String?,
      stamps: _int(j['stamps']),
      required: _int(j['required']),
      nextAt: _date(j['next_at']),
      rewardTitle: j['reward_title'] as String?,
      reward: rw is Map
          ? LoyaltyReward(
              id: '',
              code: rw['code'] as String,
              title: (rw['title'] as String?) ?? tr('Premio'),
              expiresAt: _date(rw['expires_at']),
            )
          : null,
    );
  }
}

class ScanCustomer {
  final String? name;
  final String? avatarUrl;
  final DateTime? memberSince;
  const ScanCustomer({this.name, this.avatarUrl, this.memberSince});

  static ScanCustomer? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    return ScanCustomer(
      name: (raw['name'] as String?)?.trim().isNotEmpty == true ? (raw['name'] as String).trim() : null,
      avatarUrl: raw['avatar_url'] as String?,
      memberSince: _date(raw['member_since']),
    );
  }
}

/// scan_code(): the customer's own QR (a stamp is added) or a reward code.
class LoyaltyScan {
  final String kind; // member | reward | none
  final bool success;
  final ScanCustomer? customer;
  final StampOutcome? loyalty;
  final LoyaltyReward? reward;
  const LoyaltyScan({required this.kind, this.success = false, this.customer, this.loyalty, this.reward});

  factory LoyaltyScan.fromJson(Map<String, dynamic> j) => LoyaltyScan(
        kind: (j['kind'] as String?) ?? 'none',
        success: j['success'] == true,
        customer: ScanCustomer.fromJson(j['customer']),
        loyalty: StampOutcome.fromJson(j['loyalty']),
        reward: j['reward'] is Map ? LoyaltyReward.fromJson(Map<String, dynamic>.from(j['reward'] as Map)) : null,
      );
}

class LoyaltyOverview {
  final int members;
  final int stamps30d;
  final int rewardsIssued;
  final int rewardsRedeemed;
  const LoyaltyOverview({this.members = 0, this.stamps30d = 0, this.rewardsIssued = 0, this.rewardsRedeemed = 0});
}

class LoyaltyService {
  final _client = SupabaseService.client;

  /// The signed-in customer's QR code (made on first use), cached so it
  /// still shows without internet.
  Future<String?> memberCode() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return null;
    final sp = await SharedPreferences.getInstance();
    final key = 'member_code_$uid';
    try {
      final res = await _client.rpc('my_member_code');
      if (res is String && res.isNotEmpty) {
        await sp.setString(key, res);
        return res;
      }
    } catch (_) {}
    return sp.getString(key);
  }

  /// The customer's cards; the last copy is kept for offline use.
  Future<List<LoyaltyCard>> myCards() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return const [];
    final sp = await SharedPreferences.getInstance();
    final key = 'loyalty_cards_$uid';
    List<LoyaltyCard> parse(dynamic raw) => (raw as List)
        .map((e) => LoyaltyCard.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    try {
      final res = await _client.rpc('my_loyalty_cards');
      if (res is List) {
        await sp.setString(key, jsonEncode(res));
        return parse(res);
      }
    } catch (_) {
      final cached = sp.getString(key);
      if (cached != null) return parse(jsonDecode(cached));
    }
    return const [];
  }

  /// The active card of a business, or null (none, paused, or no 019 yet).
  Future<LoyaltyProgram?> program(String businessId) async {
    try {
      final row = await _client.from('loyalty_programs').select().eq('business_id', businessId).maybeSingle();
      return row == null ? null : LoyaltyProgram.fromJson(row);
    } catch (_) {
      return null;
    }
  }

  /// Owner side: the store's card (null when it has none yet). `ready` is
  /// false when the database doesn't have the stamp card (019) yet.
  Future<({LoyaltyProgram? program, bool ready})> ownerProgram(String businessId) async {
    try {
      final row = await _client.from('loyalty_programs').select().eq('business_id', businessId).maybeSingle();
      return (program: row == null ? null : LoyaltyProgram.fromJson(row), ready: true);
    } on PostgrestException catch (e) {
      final missing = e.code == '42P01' || e.code == 'PGRST205' || e.message.contains('loyalty_programs');
      if (missing) return (program: null, ready: false);
      rethrow;
    }
  }

  /// How many stamps the signed-in customer has at one business.
  Future<int> myStampsAt(String businessId) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return 0;
    try {
      final row = await _client
          .from('loyalty_cards')
          .select('stamps')
          .eq('business_id', businessId)
          .eq('consumer_id', uid)
          .maybeSingle();
      return _int(row?['stamps']);
    } catch (_) {
      return 0;
    }
  }

  /// Business side: a member QR (adds a stamp at [businessId]) or a reward
  /// code. Null when the database doesn't have the stamp card yet.
  Future<LoyaltyScan?> scan(String code, String businessId) async {
    try {
      final res = await _client.rpc('scan_code', params: {'p_code': code, 'p_business_id': businessId});
      if (res is Map) return LoyaltyScan.fromJson(Map<String, dynamic>.from(res));
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> redeemReward(String code) async {
    final res = await _client.rpc('redeem_loyalty_reward', params: {'p_code': code});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<void> saveProgram(LoyaltyProgram p) async {
    await _client.from('loyalty_programs').upsert(p.toRow(), onConflict: 'business_id');
  }

  Future<LoyaltyOverview?> overview(String businessId) async {
    try {
      final res = await _client.rpc('loyalty_overview', params: {'p_business_id': businessId});
      if (res is! Map) return null;
      return LoyaltyOverview(
        members: _int(res['members']),
        stamps30d: _int(res['stamps_30d']),
        rewardsIssued: _int(res['rewards_issued']),
        rewardsRedeemed: _int(res['rewards_redeemed']),
      );
    } catch (_) {
      return null;
    }
  }
}

final loyaltyServiceProvider = Provider<LoyaltyService>((ref) => LoyaltyService());

final memberCodeProvider = FutureProvider<String?>((ref) async {
  ref.watch(currentUserProvider);
  return ref.read(loyaltyServiceProvider).memberCode();
});

final myLoyaltyCardsProvider = FutureProvider<List<LoyaltyCard>>((ref) async {
  ref.watch(currentUserProvider);
  return ref.read(loyaltyServiceProvider).myCards();
});

/// Owner side: a store's card settings (see [LoyaltyService.ownerProgram]).
final ownerLoyaltyProvider =
    FutureProvider.autoDispose.family<({LoyaltyProgram? program, bool ready}), String>((ref, businessId) {
  return ref.read(loyaltyServiceProvider).ownerProgram(businessId);
});

/// A business's active stamp card plus the signed-in customer's stamps there.
final businessLoyaltyProvider = FutureProvider.family<({LoyaltyProgram program, int stamps})?, String>((ref, businessId) async {
  final svc = ref.read(loyaltyServiceProvider);
  final program = await svc.program(businessId);
  if (program == null || !program.active) return null;
  final stamps = await svc.myStampsAt(businessId);
  return (program: program, stamps: stamps.clamp(0, program.stampsRequired));
});
