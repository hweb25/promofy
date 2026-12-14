import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/es.dart';
import '../../config/theme.dart';
import '../../providers/promotion_provider.dart';
import '../../models/promotion.dart';
import '../../services/search_service.dart';
import '../../widgets/business_ui.dart' show showPromofySnack;
import '../../widgets/effects.dart';
import '../../widgets/soft_ui.dart';


/// Desaturates the OSM tiles (about 20 % colour left) and lifts them a
/// little toward white, for a calm grey basemap.
const _mapTone = ColorFilter.matrix(<double>[
  0.3405, 0.5264, 0.0531, 0, 20,
  0.1565, 0.7104, 0.0531, 0, 20,
  0.1565, 0.5264, 0.2371, 0, 24,
  0, 0, 0, 1, 0,
]);
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  bool _mapReady = false;
  LatLng? _myLocation;
  Promotion? _selectedPromotion;
  String _selectedCategory = 'all';
  late DraggableScrollableController _sheetController;

  static final _categories = ['all', ...Es.categories.keys];

  // Deals per category, for the counts on the filter chips.
  Map<String, int> _countsByCategory(List<Promotion>? promos) {
    if (promos == null) return const {};
    final counts = <String, int>{'all': promos.length};
    for (final p in promos) {
      final c = _categories.contains(p.businessCategory) ? p.businessCategory! : 'other';
      counts[c] = (counts[c] ?? 0) + 1;
    }
    return counts;
  }

  bool _didFit = false;

  // Deals found with the search bar or "Buscar en esta zona". Null means the
  // map shows the usual nearby deals (nearbyPromotionsProvider).
  AsyncValue<List<Promotion>>? _area;
  LatLng? _areaCenter;
  int _areaRadius = 5000;
  bool _showSearchHere = false;

  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';

  // Businesses matching what's typed (name, deals, menu, kind, address).
  Timer? _debounce;
  String _hitsFor = '';
  List<BusinessHit> _hits = const [];
  bool _hitsLoading = false;
  bool _placeLoading = false;

  @override
  void initState() {
    super.initState();
    _sheetController = DraggableScrollableController();
    _searchFocus.addListener(() => setState(() {}));
  }

  AsyncValue<List<Promotion>> get _promosValue => _area ?? ref.read(nearbyPromotionsProvider);

  /// Loads the deals around [center] (the map's centre, a city, or the user).
  Future<void> _searchArea(LatLng center, int radius) async {
    setState(() {
      _area = const AsyncLoading();
      _areaCenter = center;
      _areaRadius = radius;
      _showSearchHere = false;
      _selectedPromotion = null;
    });
    try {
      final promos = await ref.read(promotionServiceProvider).getNearbyPromotions(
            latitude: center.latitude,
            longitude: center.longitude,
            radiusMeters: radius,
          );
      if (!mounted || _areaCenter != center) return;
      // The search measures from the middle of the area; show the distance
      // from the user instead, or none when we don't know where they are.
      const distance = Distance();
      final me = _myLocation;
      final fixed = [
        for (final p in promos)
          p.withDistance(me != null && p.latitude != null && p.longitude != null
              ? distance.as(LengthUnit.Meter, me, LatLng(p.latitude!, p.longitude!))
              : null),
      ];
      setState(() => _area = AsyncData(fixed));
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitToOffers(around: center));
    } catch (e, st) {
      if (!mounted || _areaCenter != center) return;
      setState(() => _area = AsyncError(e, st));
    }
  }

  /// Searches the part of the map on screen (radius capped at 50 km).
  void _searchVisibleArea() {
    final camera = _mapController.camera;
    final corner = camera.visibleBounds.northEast;
    final r = const Distance().as(LengthUnit.Meter, camera.center, corner).round().clamp(1000, 50000);
    _searchArea(camera.center, r);
  }

  void _reload() {
    if (_area != null && _areaCenter != null) {
      _searchArea(_areaCenter!, _areaRadius);
    } else {
      ref.invalidate(nearbyAllPromotionsProvider);
    }
  }

  static String _norm(String s) {
    const from = 'áàäâéèëêíìïîóòöôúùüûñç';
    const to = 'aaaaeeeeiiiioooouuuunc';
    final b = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString().trim();
  }

  List<City> _cityMatches() {
    final q = _norm(_query);
    if (q.isEmpty) return const [];
    return allCities.where((c) => _norm(c.name).contains(q) || _norm(c.state).contains(q)).take(5).toList();
  }

  List<Promotion> _dealMatches() {
    final q = _norm(_query);
    if (q.isEmpty) return const [];
    final promos = _promosValue.valueOrNull ?? const <Promotion>[];
    return promos
        .where((p) => _norm(p.title).contains(q) || _norm(p.businessName ?? '').contains(q))
        .take(5)
        .toList();
  }

  void _onQuery(String v) {
    setState(() => _query = v);
    _debounce?.cancel();
    final q = v.trim();
    if (q.length < 2) {
      setState(() {
        _hits = const [];
        _hitsFor = '';
        _hitsLoading = false;
      });
      return;
    }
    setState(() => _hitsLoading = true);
    _debounce = Timer(const Duration(milliseconds: 260), () => _findBusinesses(q));
  }

  Future<void> _findBusinesses(String q) async {
    final at = _mapReady ? _mapController.camera.center : _myLocation;
    try {
      final hits = await SearchService.businesses(q, lat: at?.latitude, lng: at?.longitude);
      if (!mounted || _query.trim() != q) return;
      setState(() {
        _hits = hits;
        _hitsFor = q;
        _hitsLoading = false;
      });
    } catch (_) {
      if (!mounted || _query.trim() != q) return;
      setState(() {
        _hits = const [];
        _hitsFor = q;
        _hitsLoading = false;
      });
    }
  }

  void _openBusiness(BusinessHit b) {
    _closeSearch();
    context.push('/consumer/business/${b.id}');
  }

  /// Enter on the keyboard: a city, else a business with that name, else the
  /// place in OpenStreetMap (a colonia, street, postal code…), else the first
  /// business that matched anything.
  Future<void> _submitSearch() async {
    final q = _query.trim();
    if (q.isEmpty) return;
    final cities = _cityMatches();
    if (cities.isNotEmpty) return _goToCity(cities.first);
    final hits = _hitsFor == q ? _hits : const <BusinessHit>[];
    final byName = hits.where((h) => h.matchKind == 'name').toList();
    if (byName.length == 1) return _openBusiness(byName.first);
    await _goToPlace(q, fallback: hits.isNotEmpty ? hits.first : null);
  }

  Future<void> _goToPlace(String q, {BusinessHit? fallback}) async {
    setState(() => _placeLoading = true);
    PlaceHit? place;
    try {
      place = await SearchService.place(q);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _placeLoading = false);
    if (place == null) {
      if (fallback != null) return _openBusiness(fallback);
      showPromofySnack(context, 'No encontramos «$q». Prueba con una colonia, ciudad o código postal.');
      return;
    }
    _closeSearch();
    final center = LatLng(place.lat, place.lng);
    if (_mapReady) _mapController.move(center, 14);
    _searchArea(center, 5000);
  }

  void _closeSearch() {
    _debounce?.cancel();
    _searchFocus.unfocus();
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _hits = const [];
      _hitsFor = '';
      _hitsLoading = false;
    });
  }

  void _goToCity(City c) {
    _closeSearch();
    final center = LatLng(c.lat, c.lng);
    if (_mapReady) _mapController.move(center, 12);
    _searchArea(center, 20000);
  }

  void _goToDeal(Promotion p) {
    _closeSearch();
    if (p.latitude != null && p.longitude != null && _mapReady) {
      _mapController.move(LatLng(p.latitude!, p.longitude!), 16);
    }
    setState(() => _selectedPromotion = p);
  }

  List<Promotion> _filter(List<Promotion> promos) => _selectedCategory == 'all'
      ? promos
      : promos.where((p) => (_categories.contains(p.businessCategory) ? p.businessCategory : 'other') == _selectedCategory).toList();

  /// Frames the user and the visible offers in the part of the map that is not
  /// covered by the search bar (top) or the deals sheet (bottom).
  void _fitToOffers({LatLng? around}) {
    if (!_mapReady || !mounted) return;
    final promos = _promosValue.valueOrNull ?? const <Promotion>[];
    final offers = <LatLng>[
      for (final p in _filter(promos))
        if (p.latitude != null && p.longitude != null) LatLng(p.latitude!, p.longitude!),
    ];
    // Keep the user in the frame only when they're close to the deals, so
    // deals in another city don't zoom the map out to half the world.
    const distance = Distance();
    final me = _myLocation;
    final meIsNear = me != null &&
        (offers.isEmpty || offers.any((o) => distance.as(LengthUnit.Kilometer, me, o) < 50));
    final points = <LatLng>[
      ...offers,
      if (meIsNear && around == null) me,
    ];
    if (points.isEmpty) {
      if (around != null) _mapController.move(around, 12);
      return;
    }
    if (points.length == 1) {
      _mapController.move(points.first, 15);
      return;
    }
    final size = MediaQuery.of(context).size;
    final sheet = _sheetController.isAttached ? _sheetController.size : 0.28;
    _mapController.fitCamera(CameraFit.coordinates(
      coordinates: points,
      padding: EdgeInsets.fromLTRB(40, MediaQuery.of(context).padding.top + 150, 40, size.height * sheet + 40),
      maxZoom: 16,
    ));
    _didFit = true;
  }

  void _selectCategory(String cat) {
    setState(() {
      _selectedCategory = cat;
      _selectedPromotion = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitToOffers());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _sheetController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nearby = ref.watch(nearbyPromotionsProvider);
    final nearbyPromos = _area ?? nearby;
    ref.listen(nearbyPromotionsProvider, (_, next) {
      if (next.hasValue && !_didFit && _area == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _fitToOffers());
      }
    });

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          // ── OpenStreetMap (no API key needed) ───────────────────────────
          nearbyPromos.when(
            data: (promos) {
              final filtered = _filter(promos);
              final located = filtered
                  .where((p) => p.latitude != null && p.longitude != null)
                  .toList();

              final circles = located
                  .map((p) => CircleMarker(
                        point: LatLng(p.latitude!, p.longitude!),
                        radius: (p.geofenceRadius ?? 200).toDouble(),
                        useRadiusInMeter: true,
                        color: Soft.brand.withOpacity(0.06),
                        borderColor: Soft.brand.withOpacity(0.18),
                        borderStrokeWidth: 1.5,
                      ))
                  .toList();

              final markers = located.map((p) {
                final selected = _selectedPromotion?.id == p.id;
                return Marker(
                  point: LatLng(p.latitude!, p.longitude!),
                  width: 64,
                  height: 72,
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedPromotion = p),
                    child: _MapPin(selected: selected, category: p.businessCategory ?? ''),
                  ),
                );
              }).toList();

              final first = located.isNotEmpty ? located.first : null;
              final initialCenter = _myLocation ??
                  (first != null
                      ? LatLng(first.latitude!, first.longitude!)
                      : const LatLng(4.7110, -74.0721));

              return FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 14,
                  minZoom: 3,
                  maxZoom: 19,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onMapReady: () {
                    _mapReady = true;
                    _locateMe();
                  },
                  onPositionChanged: (camera, hasGesture) {
                    if (hasGesture && !_showSearchHere) setState(() => _showSearchHere = true);
                  },
                  onTap: (_, __) {
                    _searchFocus.unfocus();
                    setState(() => _selectedPromotion = null);
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.promofy.app',
                    maxZoom: 19,
                    // Muted, near-monochrome street map so the black pins
                    // and the deals stand out.
                    tileBuilder: (context, tile, _) =>
                        ColorFiltered(colorFilter: _mapTone, child: tile),
                  ),
                  CircleLayer(circles: circles),
                  if (_myLocation != null)
                    MarkerLayer(markers: [
                      Marker(
                        point: _myLocation!,
                        width: 22,
                        height: 22,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: Soft.brandGradient,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(color: Soft.brand.withOpacity(0.16), spreadRadius: 9),
                              BoxShadow(color: Soft.brand.withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 3)),
                            ],
                          ),
                        ),
                      ),
                    ]),
                  MarkerLayer(markers: markers),
                  const RichAttributionWidget(
                    alignment: AttributionAlignment.bottomLeft,
                    showFlutterMapAttribution: false,
                    attributions: [
                      TextSourceAttribution('Colaboradores de OpenStreetMap'),
                    ],
                  ),
                ],
              );
            },
            loading: () => const Center(
                child: CircularProgressIndicator(
                    color: AppTheme.primaryColor)),
            error: (e, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded,
                        size: 48, color: AppTheme.textLight),
                    const SizedBox(height: 12),
                    const Text(
                      'No se pudieron cargar las ofertas cercanas',
                      style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: () =>
                          _reload(),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Top bar: search + category chips ────────────────────────────
          SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      // Search pill
                      Expanded(
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: AppTheme.softShadow,
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              const Icon(Icons.search_rounded, color: AppTheme.textLight, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  focusNode: _searchFocus,
                                  textInputAction: TextInputAction.search,
                                  onChanged: _onQuery,
                                  onSubmitted: (_) => _submitSearch(),
                                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textPrimary),
                                  decoration: const InputDecoration(
                                    hintText: 'Busca un negocio, platillo, colonia o ciudad',
                                    hintStyle: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textLight),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                              if (_placeLoading)
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 14),
                                  child: SizedBox(
                                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                )
                              else if (_query.isNotEmpty)
                                IconButton(
                                  onPressed: _closeSearch,
                                  icon: const Icon(Icons.close_rounded, size: 18, color: AppTheme.textSecondary),
                                  tooltip: 'Borrar',
                                )
                              else
                                const SizedBox(width: 14),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (_searchFocus.hasFocus && _query.trim().isNotEmpty)
                  _SearchResults(
                    query: _query.trim(),
                    businesses: _hitsFor == _query.trim() ? _hits : const [],
                    loading: _hitsLoading,
                    cities: _cityMatches(),
                    deals: _dealMatches(),
                    onBusiness: _openBusiness,
                    onCity: _goToCity,
                    onDeal: _goToDeal,
                    onPlace: () => _goToPlace(_query.trim()),
                  ),

                // Category filter chips
                _CategoryChips(
                  categories: _categories,
                  selected: _selectedCategory,
                  counts: _countsByCategory(nearbyPromos.valueOrNull),
                  onSelect: _selectCategory,
                ),

                if (_showSearchHere && _mapReady && !_searchFocus.hasFocus)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: PressableScale(
                      onTap: _searchVisibleArea,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: AppTheme.softShadow,
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.refresh_rounded, color: Colors.white, size: 16),
                            SizedBox(width: 6),
                            Text('Buscar en esta zona',
                                style: TextStyle(
                                    fontFamily: 'Jakarta',
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.3, end: 0, duration: 250.ms),
                  ),
              ],
            ),
          ),

          // ── Selected promotion popup ─────────────────────────────────────
          if (_selectedPromotion != null)
            Positioned(
              bottom: 260,
              left: 16,
              right: 16,
              child: _PromotionMapCard(
                promotion: _selectedPromotion!,
                onTap: () => context.push('/consumer/promotion/${_selectedPromotion!.id}'),
                onDismiss: () => setState(() => _selectedPromotion = null),
              ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.3, end: 0, duration: 300.ms),
            ),

          // ── FAB: center on me ────────────────────────────────────────────
          Positioned(
            bottom: 240,
            right: 16,
            child: FloatingActionButton(
              mini: true,
              heroTag: 'my_location',
              onPressed: _goToCurrentLocation,
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primaryColor,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.my_location_rounded, size: 22),
            ),
          ),

          // ── Bottom sheet: nearby deals list ──────────────────────────────
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.28,
            minChildSize: 0.12,
            maxChildSize: 0.65,
            snap: true,
            snapSizes: const [0.12, 0.28, 0.65],
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 24,
                      offset: Offset(0, -6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Drag handle
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.dividerColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                      child: Row(
                        children: [
                          Text(
                            _area != null ? 'Ofertas en esta zona' : 'Ofertas cercanas',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Spacer(),
                          nearbyPromos.when(
                            data: (all) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${_filter(all).length} ${_filter(all).length == 1 ? 'oferta' : 'ofertas'}',
                                style: const TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, __) => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: nearbyPromos.when(
                        data: (all) {
                          final promos = _filter(all);
                          if (promos.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor
                                            .withOpacity(0.08),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                          Icons.location_off_rounded,
                                          size: 30,
                                          color: AppTheme.primaryColor),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      all.isEmpty
                                          ? (_area != null ? 'No hay ofertas en esta zona' : 'No hay ofertas cerca')
                                          : 'No hay ofertas de ${(Es.categories[_selectedCategory] ?? _selectedCategory).toLowerCase()} cerca',
                                      style: TextStyle(
                                        fontFamily: 'Jakarta',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    if (all.isNotEmpty)
                                      TextButton(
                                        onPressed: () => _selectCategory('all'),
                                        child: Text('Ver las ${all.length} ofertas'),
                                      )
                                    else
                                    const Text(
                                      'Busca una ciudad arriba, o mueve el mapa y toca «Buscar en esta zona».',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Jakarta',
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                          return ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: promos.length,
                            itemBuilder: (context, index) {
                              final promo = promos[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _BottomSheetPromoTile(
                                  promotion: promo,
                                  onTap: () => context.push(
                                      '/consumer/promotion/${promo.id}'),
                                  onMapTap: () {
                                    if (promo.latitude != null &&
                                        promo.longitude != null) {
                                      if (_mapReady) {
                                        _mapController.move(
                                          LatLng(promo.latitude!,
                                              promo.longitude!),
                                          16,
                                        );
                                      }
                                      setState(
                                          () => _selectedPromotion = promo);
                                    }
                                  },
                                ),
                              );
                            },
                          );
                        },
                        loading: () => const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.primaryColor),
                        ),
                        error: (e, _) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.cloud_off_rounded,
                                    size: 40, color: AppTheme.textLight),
                                const SizedBox(height: 10),
                                const Text(
                                  'No se pudieron cargar las ofertas',
                                  style: TextStyle(
                                    fontFamily: 'Jakarta',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: _reload,
                                  child: const Text('Reintentar'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// On open: find the user and frame the nearby deals.
  Future<void> _locateMe() async {
    final position = await ref.read(locationServiceProvider).getCurrentPosition();
    if (position == null || !mounted) return;
    setState(() => _myLocation = LatLng(position.latitude, position.longitude));
    _fitToOffers();
  }

  /// The "center on me" button: go to the user and show the deals around them.
  Future<void> _goToCurrentLocation() async {
    final position = await ref.read(locationServiceProvider).getCurrentPosition();
    if (!mounted) return;
    if (position == null) {
      showPromofySnack(context, 'Prende la ubicación para ver las ofertas que tienes cerquita.');
      return;
    }
    final here = LatLng(position.latitude, position.longitude);
    setState(() => _myLocation = here);
    if (_mapReady) _mapController.move(here, 14);
    _searchArea(here, 5000);
  }
}

// ── Promotion map popup card ──────────────────────────────────────────────────
class _PromotionMapCard extends StatelessWidget {
  final Promotion promotion;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _PromotionMapCard({
    required this.promotion,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            // The deal's photo, with the discount on it
            _PromoThumb(promotion: promotion, size: 64, radius: 18, showDiscount: true),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    promotion.title,
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    promotion.businessName ?? '',
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  if (promotion.distanceMeters != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            size: 12, color: AppTheme.primaryColor),
                        const SizedBox(width: 3),
                        Text(
                          promotion.formattedDistance,
                          style: const TextStyle(
                            fontFamily: 'Jakarta',
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Dismiss
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: onDismiss,
              color: AppTheme.textLight,
            ),
          ],
        ),
      ),
    );
  }
}

/// Square thumbnail of a deal: its photo, else the business logo, else the
/// discount on brand blue (or the kind of business on a soft tint).
class _PromoThumb extends StatelessWidget {
  final Promotion promotion;
  final double size;
  final double radius;
  final bool showDiscount;
  final Color? fallbackColor;

  const _PromoThumb({
    required this.promotion,
    required this.size,
    required this.radius,
    this.showDiscount = false,
    this.fallbackColor,
  });

  String? get _url {
    for (final u in [promotion.imageUrl, promotion.businessLogo]) {
      if (u != null && u.trim().isNotEmpty) return u;
    }
    return null;
  }

  /// No photo and no logo (or it failed to load): a pale tile with the
  /// category icon, never a dark block.
  Widget _fallback() {
    final c = fallbackColor ?? Soft.accentDeep;
    return Container(
      color: fallbackColor != null ? fallbackColor!.withOpacity(0.12) : Soft.blueTile,
      alignment: showDiscount ? const Alignment(0, -0.35) : Alignment.center,
      child: Icon(AppTheme.categoryIcon(promotion.businessCategory ?? ''), size: size * 0.38, color: c),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = _url;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: url == null
            ? null
            : [BoxShadow(color: Colors.black.withOpacity(0.10), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url == null)
              _fallback()
            else
              CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 200),
                placeholder: (_, __) => Container(color: Soft.greyTile),
                errorWidget: (_, __, ___) => _fallback(),
              ),
            if (showDiscount)
              Positioned(
                left: 5,
                bottom: 5,
                child: Container(
                  constraints: BoxConstraints(maxWidth: size - 10),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(color: Soft.accent, borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    promotion.discountLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Bottom sheet promo tile ───────────────────────────────────────────────────
class _BottomSheetPromoTile extends StatelessWidget {
  final Promotion promotion;
  final VoidCallback onTap;
  final VoidCallback onMapTap;

  const _BottomSheetPromoTile({
    required this.promotion,
    required this.onTap,
    required this.onMapTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.categoryColor(promotion.businessCategory ?? '');

    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppTheme.softShadow,
        ),
        child: Row(
          children: [
            // The deal's photo (or the kind of business, if it has none)
            _PromoThumb(promotion: promotion, size: 50, radius: 14, fallbackColor: color),
            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    promotion.title,
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    promotion.businessName ?? 'Negocio local',
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Discount + map
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Soft.brand.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    promotion.discountLabel,
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Soft.brand,
                    ),
                  ),
                ),
                if (promotion.distanceMeters != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    promotion.formattedDistance,
                    style: const TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: Soft.muted,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  final bool selected;
  final String category;
  const _MapPin({required this.selected, required this.category});

  @override
  Widget build(BuildContext context) {
    final d = selected ? 46.0 : 36.0;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          width: d,
          height: d,
          decoration: BoxDecoration(
            gradient: Soft.brandGradient,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: selected ? 3.5 : 3),
            boxShadow: [
              if (selected) BoxShadow(color: Soft.brand.withOpacity(0.16), spreadRadius: 7),
              BoxShadow(
                color: Soft.brandDeep.withOpacity(selected ? 0.35 : 0.25),
                blurRadius: selected ? 16 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(Es.categoryIcons[category] ?? Icons.local_offer_rounded, color: Colors.white, size: d * 0.46),
        ),
        CustomPaint(size: const Size(12, 7), painter: _PinTipPainter()),
      ],
    );
  }
}

class _PinTipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawShadow(path, Soft.brandDeep.withOpacity(0.4), 2, false);
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


/// Filter chips over the map: icon, name and how many deals each has.
/// Categories without deals are hidden (unless selected); the row fades at
/// the edge so it's clear it scrolls, and the tapped chip slides into view.
class _CategoryChips extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final Map<String, int> counts;
  final ValueChanged<String> onSelect;

  const _CategoryChips({
    required this.categories,
    required this.selected,
    required this.counts,
    required this.onSelect,
  });

  static String _shortLabel(String c) => c == 'all' ? 'Todas' : Es.categoryShort(c);

  static IconData _icon(String c) =>
      c == 'all' ? Icons.apps_rounded : (Es.categoryIcons[c] ?? Icons.storefront_rounded);

  @override
  Widget build(BuildContext context) {
    final visible = counts.isEmpty
        ? categories.where((c) => c != 'other').toList()
        : categories.where((c) => c == 'all' || c == selected || (counts[c] ?? 0) > 0).toList();

    return SizedBox(
      height: 46,
      child: ShaderMask(
        shaderCallback: (r) => const LinearGradient(
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 0.9, 1],
        ).createShader(r),
        blendMode: BlendMode.dstIn,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 32, 0),
          clipBehavior: Clip.none,
          itemCount: visible.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final cat = visible[i];
            return Builder(builder: (chipContext) {
              return _Chip(
                label: _shortLabel(cat),
                icon: _icon(cat),
                count: counts[cat],
                selected: cat == selected,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(cat);
                  Scrollable.ensureVisible(chipContext,
                      alignment: 0.5,
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic);
                },
              );
            });
          },
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.icon,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : Soft.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: count == null ? label : '$label, $count ofertas',
      child: PressableScale(
        onTap: onTap,
        pressedScale: 0.94,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          height: 44,
          padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
          decoration: BoxDecoration(
            gradient: selected ? Soft.brandGradient : null,
            color: selected ? null : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? Colors.transparent : const Color(0xFFE6ECF8),
              width: 1,
            ),
            boxShadow: selected
                ? Soft.brandGlow
                : [
                    BoxShadow(
                      color: Soft.brand.withOpacity(0.10),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: selected ? Colors.white.withOpacity(0.2) : Soft.brand.withOpacity(0.09),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 17, color: selected ? Colors.white : Soft.brand),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: fg),
              ),
              if (count != null && count! > 0) ...[
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  constraints: const BoxConstraints(minWidth: 22),
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : Soft.grey,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Soft.brand : Soft.muted,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Search results under the search bar: cities first, then deals ────────────
class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.query,
    required this.businesses,
    required this.loading,
    required this.cities,
    required this.deals,
    required this.onBusiness,
    required this.onCity,
    required this.onDeal,
    required this.onPlace,
  });

  final String query;
  final List<BusinessHit> businesses;
  final bool loading;
  final List<City> cities;
  final List<Promotion> deals;
  final ValueChanged<BusinessHit> onBusiness;
  final ValueChanged<City> onCity;
  final ValueChanged<Promotion> onDeal;
  final VoidCallback onPlace;

  static String _why(BusinessHit b) {
    final m = b.matched;
    switch (b.matchKind) {
      case 'deal':
        return m != null ? 'Oferta: $m' : 'Tiene una oferta';
      case 'menu':
        return m != null ? 'En el menú: $m' : 'En su menú';
      default:
        if (b.activeDeals == 1) return '1 oferta activa';
        if (b.activeDeals > 1) return '${b.activeDeals} ofertas activas';
        return b.city;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget label(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
          child: Text(text.toUpperCase(),
              style: const TextStyle(
                  fontFamily: 'Jakarta', fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Soft.muted)),
        );

    Widget row({required Widget leading, required String title, required String subtitle, String? trailing, required VoidCallback onTap}) =>
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                      if (subtitle.isNotEmpty)
                        Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  Text(trailing,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ],
            ),
          ),
        );

    Widget iconBox(IconData icon) => Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: AppTheme.inputFill, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18, color: AppTheme.textPrimary),
        );

    final children = <Widget>[
      if (businesses.isNotEmpty) ...[
        label('Negocios'),
        for (final b in businesses)
          row(
            leading: b.logoUrl != null
                ? LogoAvatar(b.logoUrl, size: 36, radius: 10)
                : iconBox(AppTheme.categoryIcon(b.category)),
            title: b.name,
            subtitle: [Es.category(b.category), _why(b)].where((s) => s.isNotEmpty).join(' · '),
            trailing: b.distanceMeters != null ? Es.distance(b.distanceMeters) : null,
            onTap: () => onBusiness(b),
          ),
      ] else if (loading)
        const Padding(
          padding: EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: Row(
            children: [
              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 10),
              Text('Buscando negocios…',
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      if (cities.isNotEmpty) ...[
        label('Ciudades'),
        for (final c in cities)
          row(
            leading: iconBox(Icons.location_city_rounded),
            title: c.name,
            subtitle: '${c.state} · ${c.countryName}',
            onTap: () => onCity(c),
          ),
      ],
      if (deals.isNotEmpty) ...[
        label('Ofertas en el mapa'),
        for (final p in deals)
          row(
            leading: iconBox(Icons.local_offer_rounded),
            title: p.title,
            subtitle: p.businessName ?? 'Oferta',
            onTap: () => onDeal(p),
          ),
      ],
      if (query.length >= 2) ...[
        const Divider(height: 12, color: Soft.line),
        row(
          leading: iconBox(Icons.travel_explore_rounded),
          title: 'Buscar «$query» en el mapa',
          subtitle: 'Una colonia, calle, ciudad o código postal',
          onTap: onPlace,
        ),
      ],
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 6),
        children: children,
      ),
    );
  }
}
