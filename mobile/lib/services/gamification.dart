import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ordering.dart';
import '../models/redemption.dart';
import '../providers/promotion_provider.dart';
import 'favorites.dart';
import 'loyalty_service.dart';
import 'ordering_service.dart';
import 'supabase_service.dart';
import 'package:promofy/config/i18n.dart';

/// Points, levels, badges and a weekly streak for customers, worked out from
/// what the customer already did (coupons, orders, appointments, stamps).
/// The server has the same rules (migration 023, `my_gamification`) and is the
/// one that counts: a level unlocks the deals businesses make exclusive to it.
class Points {
  static const claim = 10; // a coupon saved
  static const redeem = 40; // a coupon used at the business
  static const newPlace = 25; // first coupon used at a business
  static const order = 30; // an order picked up or delivered
  static const appointment = 30; // an appointment attended
  static const stamp = 15; // a loyalty stamp
  static const streakWeek = 20; // each week of the current streak (up to 8)
}

class Level {
  final int index;
  final String name;
  final int minPoints;
  final IconData icon;
  const Level(this.index, this.name, this.minPoints, this.icon);
}

List<Level> get levels => [
      Level(0, tr('Explorador'), 0, Icons.explore_outlined),
      Level(1, tr('Cazador de ofertas'), 100, Icons.local_offer_outlined),
      Level(2, tr('Conocedor'), 300, Icons.workspace_premium_outlined),
      Level(3, tr('Experto local'), 700, Icons.military_tech_outlined),
      Level(4, tr('Leyenda Promofy'), 1500, Icons.emoji_events_outlined),
    ];

class Achievement {
  final String id;
  final String title;
  final String hint;
  final IconData icon;
  final int progress;
  final int goal;
  const Achievement(this.id, this.title, this.hint, this.icon, this.progress, this.goal);
  bool get earned => progress >= goal;
  double get ratio => goal == 0 ? 1 : (progress / goal).clamp(0, 1).toDouble();
}

class Gamification {
  final int points;
  final int claimed;
  final int redeemed;
  final int places;
  final int orders;
  final int appointments;
  final int stamps;
  final int favorites;
  final int streakWeeks;
  final bool activeThisWeek;

  const Gamification({
    this.points = 0,
    this.claimed = 0,
    this.redeemed = 0,
    this.places = 0,
    this.orders = 0,
    this.appointments = 0,
    this.stamps = 0,
    this.favorites = 0,
    this.streakWeeks = 0,
    this.activeThisWeek = false,
  });

  Level get level => levels.lastWhere((l) => points >= l.minPoints);
  Level? get next => level.index + 1 < levels.length ? levels[level.index + 1] : null;

  /// 0..1 progress from the current level to the next one.
  double get progress {
    final n = next;
    if (n == null) return 1;
    return ((points - level.minPoints) / (n.minPoints - level.minPoints)).clamp(0, 1).toDouble();
  }

  int get toNext => next == null ? 0 : next!.minPoints - points;

  List<Achievement> get badges => [
        Achievement('first_claim', tr('Primer cupón'), tr('Guarda tu primer cupón'), Icons.bookmark_added_outlined, claimed, 1),
        Achievement('first_redeem', tr('Primer canje'), tr('Usa un cupón en un negocio'), Icons.qr_code_2_rounded, redeemed, 1),
        Achievement('hunter', tr('Cazador'), tr('Usa 5 cupones'), Icons.local_fire_department_outlined, redeemed, 5),
        Achievement('explorer', tr('Explorador de tu zona'), tr('Usa cupones en 3 negocios distintos'), Icons.travel_explore_rounded, places, 3),
        Achievement('streak', tr('Constante'), tr('Usa Promofy 3 semanas seguidas'), Icons.bolt_rounded, streakWeeks, 3),
        Achievement('order', tr('Primer pedido'), tr('Recibe un pedido o asiste a una cita'), Icons.shopping_bag_outlined, orders + appointments, 1),
        Achievement('loyal', tr('Cliente fiel'), tr('Junta 5 sellos de lealtad'), Icons.verified_outlined, stamps, 5),
        Achievement('collector', tr('Coleccionista'), tr('Guarda 5 ofertas en favoritos'), Icons.favorite_border_rounded, favorites, 5),
        Achievement('vip', tr('VIP'), tr('Usa 20 cupones'), Icons.diamond_outlined, redeemed, 20),
      ];

  int get earnedBadges => badges.where((b) => b.earned).length;

  /// Level number as businesses see it (1 to 5).
  int get levelNumber => level.index + 1;

  /// Whether this customer's level lets them use a deal.
  bool canUse(int minLevel) => levelNumber >= minLevel;

  /// From the server's `my_gamification()` (migration 023).
  static Gamification fromServer(Map<String, dynamic> j, {int favorites = 0}) {
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    return Gamification(
      points: n('points'),
      claimed: n('claimed'),
      redeemed: n('redeemed'),
      places: n('places'),
      orders: n('orders'),
      appointments: n('appointments'),
      stamps: n('stamps'),
      favorites: favorites,
      streakWeeks: n('streak_weeks'),
      activeThisWeek: n('streak_weeks') > 0,
    );
  }

  static Gamification compute({
    required List<Redemption> redemptions,
    List<CustomerOrder> orders = const [],
    List<CustomerAppointment> appointments = const [],
    int stamps = 0,
    int favorites = 0,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final used = redemptions.where((r) => r.isRedeemed).toList();
    final places = used.map((r) => r.businessId).toSet().length;
    final doneOrders = orders.where((o) => o.status == 'completed').length;
    final doneAppts = appointments.where((a) => a.status == 'completed').length;

    // Weeks (Monday start) with any coupon saved or used.
    DateTime weekOf(DateTime d) {
      final day = DateTime(d.year, d.month, d.day);
      return day.subtract(Duration(days: day.weekday - 1));
    }

    final weeks = <DateTime>{
      for (final r in redemptions) weekOf(r.claimedAt.toLocal()),
      for (final r in used)
        if (r.redeemedAt != null) weekOf(r.redeemedAt!.toLocal()),
    };
    final thisWeek = weekOf(today);
    final active = weeks.contains(thisWeek);
    // The streak still counts if this week has nothing yet but last week did.
    var cursor = active ? thisWeek : thisWeek.subtract(const Duration(days: 7));
    var streak = 0;
    while (weeks.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 7));
    }

    final points = redemptions.length * Points.claim +
        used.length * Points.redeem +
        places * Points.newPlace +
        doneOrders * Points.order +
        doneAppts * Points.appointment +
        stamps * Points.stamp +
        streak.clamp(0, 8) * Points.streakWeek;

    return Gamification(
      points: points,
      claimed: redemptions.length,
      redeemed: used.length,
      places: places,
      orders: doneOrders,
      appointments: doneAppts,
      stamps: stamps,
      favorites: favorites,
      streakWeeks: streak,
      activeThisWeek: active,
    );
  }
}

/// Level 1..5 → its [Level].
Level levelNumbered(int n) => levels[(n - 1).clamp(0, levels.length - 1)];

final gamificationProvider = FutureProvider<Gamification>((ref) async {
  final redemptions = await ref.watch(myRedemptionsProvider.future);
  final favorites = ref.watch(favoritesProvider).length;
  // The server's count is the one that unlocks exclusive deals.
  try {
    final r = await SupabaseService.client.rpc('my_gamification');
    if (r is Map) return Gamification.fromServer(Map<String, dynamic>.from(r), favorites: favorites);
  } catch (_) {
    // Before migration 023, or offline: work it out here.
  }
  // Orders, appointments and stamps are extras: a failure there never hides
  // the points the customer already has.
  List<CustomerOrder> orders = const [];
  List<CustomerAppointment> appts = const [];
  var stamps = 0;
  await Future.wait([
    OrderingService.myOrders().then((v) => orders = v).catchError((_) => orders),
    OrderingService.myAppointments().then((v) => appts = v).catchError((_) => appts),
    ref
        .watch(myLoyaltyCardsProvider.future)
        .then((cards) => stamps = cards.fold<int>(0, (s, c) => s + (c.totalStamps > 0 ? c.totalStamps : c.stamps)))
        .catchError((_) => stamps),
  ]);
  return Gamification.compute(
    redemptions: redemptions,
    orders: orders,
    appointments: appts,
    stamps: stamps,
    favorites: favorites,
  );
});

/// Remembers the last level the customer saw, to celebrate a level up once.
class LevelMemory {
  static const _key = 'gamification_seen_level';

  /// The new level if it is higher than the last one seen (and stores it).
  static Future<Level?> newLevel(Gamification g) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getInt(_key);
    await prefs.setInt(_key, g.level.index);
    if (seen == null) return null; // first time: nothing to celebrate yet
    return g.level.index > seen ? g.level : null;
  }
}
