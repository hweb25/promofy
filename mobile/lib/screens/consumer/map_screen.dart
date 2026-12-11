import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/es.dart';
import '../../config/theme.dart';
import '../../providers/promotion_provider.dart';
import '../../models/promotion.dart';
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

  static const _categories = ['all', 'restaurant', 'cafe', 'bar', 'bakery', 'food_truck', 'other'];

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

  @override
  void initState() {
    super.initState();
    _sheetController = DraggableScrollableController();
  }

  List<Promotion> _filter(List<Promotion> promos) => _selectedCategory == 'all'
      ? promos
      : promos.where((p) => (_categories.contains(p.businessCategory) ? p.businessCategory : 'other') == _selectedCategory).toList();

  /// Frames the user and the visible offers in the part of the map that is not
  /// covered by the search bar (top) or the deals sheet (bottom).
  void _fitToOffers() {
    if (!_mapReady || !mounted) return;
    final promos = ref.read(nearbyPromotionsProvider).valueOrNull ?? const <Promotion>[];
    final points = <LatLng>[
      for (final p in _filter(promos))
        if (p.latitude != null && p.longitude != null) LatLng(p.latitude!, p.longitude!),
      if (_myLocation != null) _myLocation!,
    ];
    if (points.isEmpty) return;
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
    _sheetController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nearbyPromos = ref.watch(nearbyPromotionsProvider);
    ref.listen(nearbyPromotionsProvider, (_, next) {
      if (next.hasValue && !_didFit) {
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
                    _goToCurrentLocation();
                  },
                  onTap: (_, __) => setState(() => _selectedPromotion = null),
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
                          ref.invalidate(nearbyPromotionsProvider),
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
                          child: const Row(
                            children: [
                              SizedBox(width: 14),
                              Icon(Icons.search_rounded,
                                  color: AppTheme.textLight, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Buscar en el mapa...',
                                style: TextStyle(
                                  fontFamily: 'Jakarta',
                                  fontSize: 13,
                                  color: AppTheme.textLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Category filter chips
                _CategoryChips(
                  categories: _categories,
                  selected: _selectedCategory,
                  counts: _countsByCategory(nearbyPromos.valueOrNull),
                  onSelect: _selectCategory,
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
                            'Ofertas cercanas',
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
                                          ? 'No hay ofertas cerca'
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
                                      'Mueve el mapa o cambia tus intereses.',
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
                                  onPressed: () => ref
                                      .invalidate(nearbyPromotionsProvider),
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

  Future<void> _goToCurrentLocation() async {
    final locationService = ref.read(locationServiceProvider);
    final position = await locationService.getCurrentPosition();
    if (position == null || !mounted) return;
    final here = LatLng(position.latitude, position.longitude);
    setState(() => _myLocation = here);
    _fitToOffers();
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
            // Discount badge
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: Soft.brandGradient,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: Soft.brand.withOpacity(0.22), blurRadius: 12, offset: const Offset(0, 5))],
              ),
              child: Center(
                child: Text(
                  promotion.discountLabel,
                  style: const TextStyle(
                    fontFamily: 'Jakarta',
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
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
            // Icon
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                AppTheme.categoryIcon(promotion.businessCategory ?? ''),
                size: 22,
                color: color,
              ),
            ),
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

  static const _short = {
    'all': 'Todas',
    'restaurant': 'Restaurantes',
    'cafe': 'Cafeterías',
    'bar': 'Bares',
    'bakery': 'Postres',
    'food_truck': 'Food trucks',
    'other': 'Otros',
  };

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
                label: _short[cat] ?? (Es.categories[cat] ?? cat),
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
