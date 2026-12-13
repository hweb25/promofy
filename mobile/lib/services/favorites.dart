import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/promotion.dart';

/// Deals the person liked ("¡Me late!": swipe right or the heart), kept on
/// this phone, newest first. Ended deals drop off by themselves.
class Favorites extends StateNotifier<List<Promotion>> {
  Favorites() : super(const []) {
    _load();
  }

  static const _key = 'favorite_deals_v1';
  static const _max = 200;

  Future<void> _load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_key);
      if (raw == null) return;
      final now = DateTime.now();
      final list = (jsonDecode(raw) as List)
          .map((j) {
            try {
              return Promotion.fromJson(Map<String, dynamic>.from(j as Map));
            } catch (_) {
              return null;
            }
          })
          .whereType<Promotion>()
          .where((p) => p.endsAt.isAfter(now))
          .toList();
      if (mounted) state = list;
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_key, jsonEncode(state.map((p) => p.toCache()).toList()));
    } catch (_) {}
  }

  bool has(String id) => state.any((p) => p.id == id);

  void add(Promotion p) {
    state = [p, ...state.where((x) => x.id != p.id)].take(_max).toList();
    _save();
  }

  void remove(String id) {
    state = state.where((p) => p.id != id).toList();
    _save();
  }

  /// Returns true when the deal is now saved.
  bool toggle(Promotion p) {
    if (has(p.id)) {
      remove(p.id);
      return false;
    }
    add(p);
    return true;
  }
}

final favoritesProvider = StateNotifierProvider<Favorites, List<Promotion>>((ref) => Favorites());
