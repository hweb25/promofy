import 'package:flutter/material.dart';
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

  static const _categories = ['all', 'restaurant', 'bar', 'cafe', 'food_truck', 'bakery'];

  bool _didFit = false;

  @override
  void initState() {
    super.initState();
    _sheetController = DraggableScrollableController();
  }

  List<Promotion> _filter(List<Promotion> promos) => _selectedCategory == 'all'
      ? promos
      : promos.where((p) => p.businessCategory == _selectedCategory).toList();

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
                        color: AppTheme.primaryColor.withOpacity(0.08),
                        borderColor: AppTheme.primaryColor.withOpacity(0.25),
                        borderStrokeWidth: 2,
                      ))
                  .toList();

              final markers = located.map((p) {
                final selected = _selectedPromotion?.id == p.id;
                return Marker(
                  point: LatLng(p.latitude!, p.longitude!),
                  width: selected ? 56 : 46,
                  height: selected ? 66 : 54,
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
                            color: const Color(0xFF2F80ED),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2F80ED).withOpacity(0.35),
                                blurRadius: 10,
                                spreadRadius: 4,
                              ),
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
                        fontFamily: 'Poppins',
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
                                  fontFamily: 'Poppins',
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
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: _categories.length,
                    itemBuilder: (context, i) {
                      final cat = _categories[i];
                      final isSelected = cat == _selectedCategory;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: PressableScale(
                          onTap: () => _selectCategory(cat),
                          pressedScale: 0.94,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.primaryColor
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: Text(
                              cat == 'all' ? 'Todas' : (Es.categories[cat] ?? cat),
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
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
                                  fontFamily: 'Poppins',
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
                                        fontFamily: 'Poppins',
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
                                        fontFamily: 'Poppins',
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
                                    fontFamily: 'Poppins',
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
                gradient: AppTheme.accentGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  promotion.discountLabel,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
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
                      fontFamily: 'Poppins',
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
                      fontFamily: 'Poppins',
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
                            fontFamily: 'Poppins',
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
                      fontFamily: 'Poppins',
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
                      fontFamily: 'Poppins',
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
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: AppTheme.accentGradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    promotion.discountLabel,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (promotion.distanceMeters != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    promotion.formattedDistance,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryColor,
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
    final d = selected ? 48.0 : 38.0;
    final bg = selected ? AppTheme.secondaryColor : AppTheme.primaryColor;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: d,
          height: d,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 3))],
          ),
          child: Icon(AppTheme.categoryIcon(category), color: Colors.white, size: selected ? 22 : 18),
        ),
        CustomPaint(size: const Size(12, 8), painter: _PinTail(bg)),
      ],
    );
  }
}

class _PinTail extends CustomPainter {
  final Color color;
  _PinTail(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PinTail old) => old.color != color;
}
