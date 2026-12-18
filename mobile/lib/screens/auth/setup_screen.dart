import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/supabase_service.dart';
import '../../config/es.dart';
import '../../providers/prefs_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// Two quick steps after sign-up: choose your city, then what you like.
/// The home, map and alerts then only show deals that match.
class SetupScreen extends ConsumerStatefulWidget {
  final bool editing;
  final int initialStep;
  const SetupScreen({super.key, this.editing = false, this.initialStep = 0});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  int _step = 0;
  String? _city;
  final Set<String> _interests = {};
  String _query = '';
  bool _saving = false;
  bool _locating = false;

  void _pick(City c) {
    HapticFeedback.selectionClick();
    setState(() => _city = c.name);
    // Casablanca → French, Mexico/Spain → Spanish (unless chosen by hand).
    followZoneLang(c.country);
  }

  /// Picks the closest city or neighbourhood to the phone.
  Future<void> _useLocation() async {
    setState(() => _locating = true);
    final pos = await ref.read(locationServiceProvider).getCurrentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('Activa tu ubicación para encontrar tu zona.'), style: const TextStyle(fontFamily: 'Jakarta')),
      ));
      return;
    }
    // Inside a neighbourhood (Maârif, CFC…) → that one; else the nearest city.
    City? zone, city;
    var zoneD = double.infinity, cityD = double.infinity;
    for (final c in allCities) {
      final d = Geolocator.distanceBetween(pos.latitude, pos.longitude, c.lat, c.lng);
      if (c.radiusMeters < 20000) {
        if (d <= c.radiusMeters && d < zoneD) (zone, zoneD) = (c, d);
      } else if (d < cityD) {
        (city, cityD) = (c, d);
      }
    }
    final best = zone ?? (cityD <= 80000 ? city : null);
    if (best == null) {
      followZoneLang(countryAt(pos.latitude, pos.longitude));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('Aún no llegamos a tu zona. Elige la ciudad más cercana.'),
            style: const TextStyle(fontFamily: 'Jakarta')),
      ));
      return;
    }
    _pick(best);
  }

  @override
  void initState() {
    super.initState();
    final prefs = UserPrefs.current;
    _city = prefs.city;
    _interests.addAll(prefs.interests);
    // Jump straight to interests when editing them (needs a city first).
    if (widget.initialStep == 1 && _city != null) _step = 1;
  }

  Future<void> _finish() async {
    // No real session (e.g. the email isn't confirmed yet): sign in first.
    if (SupabaseService.auth.currentSession == null) {
      await saveUserPrefs(city: _city!, interests: _interests.toList());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('¡Listo! Inicia sesión para ver tus ofertas.'), style: TextStyle(fontFamily: 'Jakarta')),
        behavior: SnackBarBehavior.floating,
      ));
      context.go('/auth/login');
      return;
    }
    setState(() => _saving = true);
    try {
      await saveUserPrefs(city: _city!, interests: _interests.toList());
      ref.invalidate(userPrefsProvider);
      ref.invalidate(nearbyAllPromotionsProvider);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      if (widget.editing && context.canPop()) {
        context.pop();
      } else {
        context.go('/consumer');
      }
    } catch (e) {
      debugPrint('setup save: $e');
      if (!mounted) return;
      // The choice is kept on the phone; carry on unless even that failed.
      if (UserPrefs.current.setupDone) {
        ref.invalidate(userPrefsProvider);
        ref.invalidate(nearbyAllPromotionsProvider);
        if (widget.editing && context.canPop()) {
          context.pop();
        } else {
          context.go('/consumer');
        }
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('No se pudo guardar. Vuelve a intentarlo.'), style: TextStyle(fontFamily: 'Jakarta')),
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGo = _step == 0 ? _city != null : _interests.isNotEmpty;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Soft.brandDeep,
        body: DecoratedBox(
          // Same blue as the splash and login, so the app feels like one piece.
          decoration: const BoxDecoration(gradient: Soft.brandBackdrop),
          child: Stack(
            children: [
              Positioned(
                right: -36,
                top: 40,
                child: Opacity(
                  opacity: 0.10,
                  child: Image.asset('assets/images/promofy_symbol_white.png', width: 190),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Row(
                        children: [
                          if (_step == 1 || widget.editing)
                            SoftIconButton(
                              icon: Icons.chevron_left_rounded,
                              background: Colors.white.withOpacity(0.16),
                              color: Colors.white,
                              onTap: () {
                                if (_step == 1) {
                                  setState(() => _step = 0);
                                } else if (context.canPop()) {
                                  context.pop();
                                }
                              },
                            )
                          else
                            const SizedBox(width: 48, height: 48),
                          const Spacer(),
                          _StepDots(step: _step),
                          const Spacer(),
                          const SizedBox(width: 48),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_step == 0 ? tr('¿En qué ciudad\nestás?') : tr('¿Qué se te\nantoja?'),
                            style: const TextStyle(
                                fontFamily: 'Jakarta',
                                fontSize: 32,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.8,
                                color: Colors.white)),
                        const SizedBox(height: 8),
                        Text(
                            _step == 0
                                ? tr('Te enseñamos las ofertas de tu ciudad.')
                                : tr('Escoge uno o varios. Solo te enseñamos y te avisamos de lo que elijas.'),
                            style: TextStyle(
                                fontFamily: 'Jakarta', fontSize: 14, color: Colors.white.withOpacity(0.78))),
                      ],
                    ),
                  ).animate(key: ValueKey(_step)).fadeIn(duration: 300.ms).slideX(begin: 0.06, end: 0),
                  const SizedBox(height: 24),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                child: _step == 0 ? _cities() : _interestGrid(),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                              child: SizedBox(
                                width: double.infinity,
                                height: 60,
                                child: ElevatedButton(
                                  onPressed: !canGo || _saving
                                      ? null
                                      : () {
                                          HapticFeedback.selectionClick();
                                          if (_step == 0) {
                                            setState(() => _step = 1);
                                          } else {
                                            _finish();
                                          }
                                        },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Soft.brand,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: Soft.greyTile,
                                    disabledForegroundColor: Soft.muted,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                                  ),
                                  child: _saving
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                                      : Text(
                                          _step == 0
                                              ? tr('Continuar')
                                              : (widget.editing ? tr('Guardar') : tr('¡Órale, a ver ofertas!')),
                                          style: const TextStyle(
                                              fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cities() {
    final q = _query.toLowerCase();
    final list = allCities
        .where((c) =>
            q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            c.state.toLowerCase().contains(q) ||
            c.countryName.toLowerCase().contains(q))
        .toList();
    return Column(
      key: const ValueKey('cities'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15),
            decoration: InputDecoration(
              hintText: tr('Buscar ciudad'),
              prefixIcon: const Icon(Icons.search_rounded, color: Soft.brand),
              filled: true,
              fillColor: Soft.grey,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              enabledBorder:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              focusedBorder:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _locating ? null : _useLocation,
              style: TextButton.styleFrom(foregroundColor: Soft.brand),
              icon: _locating
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location_rounded, size: 18),
              label: Text(tr('Usar mi ubicación'),
                  style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final c = list[i];
              final selected = c.name == _city;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: selected ? Soft.brand : Soft.grey,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _pick(c),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: selected ? Colors.white.withOpacity(0.18) : Colors.white,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(Icons.location_city_rounded,
                                size: 20, color: selected ? Colors.white : Soft.brand),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name,
                                    style: TextStyle(
                                        fontFamily: 'Jakarta',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: selected ? Colors.white : Soft.ink)),
                                Text('${c.state} · ${c.countryName}',
                                    style: TextStyle(
                                        fontFamily: 'Jakarta',
                                        fontSize: 12,
                                        color: selected ? Colors.white70 : Soft.muted)),
                              ],
                            ),
                          ),
                          if (selected) const Icon(Icons.check_circle_rounded, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Compact picker: categories as small chips, grouped by section, so the
  /// whole list fits in about one screen instead of a dozen big tiles.
  Widget _interestGrid() {
    final grouped = {for (final g in Es.categoryGroups) ...g.$2};
    final leftover = Es.categories.keys.where((k) => !grouped.contains(k)).toList();
    final groups = [
      for (final g in Es.categoryGroups) (g.$1, g.$2),
      if (leftover.isNotEmpty) (tr('Más'), leftover),
    ];
    return ListView(
      key: const ValueKey('interests'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      children: [
        for (var gi = 0; gi < groups.length; gi++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _groupHeader(groups[gi].$1, groups[gi].$2),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final k in groups[gi].$2) _interestChip(k)],
                ),
              ],
            ),
          ).animate().fadeIn(delay: (50 * gi).ms, duration: 250.ms),
      ],
    );
  }

  Widget _groupHeader(String title, List<String> keys) {
    final all = keys.every(_interests.contains);
    return Row(
      children: [
        Expanded(
          child: Text(title,
              style: const TextStyle(
                  fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: Soft.muted)),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => all ? _interests.removeAll(keys) : _interests.addAll(keys));
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(all ? tr('Quitar') : tr('Todas'),
                style: const TextStyle(
                    fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: Soft.brand)),
          ),
        ),
      ],
    );
  }

  // Shorter names for the longest categories, so more chips fit per row.
  static Map<String, String> get _shortLabels => {'pastry': tr('Pastelerías'), 'ice_cream': tr('Heladerías'), 'grocery': tr('Abarrotes')};

  Widget _interestChip(String k) {
    final on = _interests.contains(k);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => on ? _interests.remove(k) : _interests.add(k));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: on ? Soft.brand : Soft.grey,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(on ? Icons.check_rounded : Es.categoryIcons[k],
                  size: 18, color: on ? Colors.white : Soft.ink),
              const SizedBox(width: 8),
              Text(_shortLabels[k] ?? Es.categories[k]!,
                  style: TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: on ? Colors.white : Soft.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  final int step;
  const _StepDots({required this.step});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 2; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == step ? 26 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == step ? Colors.white : Colors.white.withOpacity(0.35),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
