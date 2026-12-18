import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:go_router/go_router.dart';
import '../../config/es.dart';
import '../../config/theme.dart';
import '../../models/business.dart';
import '../../providers/business_provider.dart';
import '../../services/location_service.dart';
import 'package:promofy/config/i18n.dart';

/// Edit a store ([business] given) or add a new one ([business] null).
class BusinessFormScreen extends ConsumerStatefulWidget {
  const BusinessFormScreen({super.key, this.business});

  final Business? business;

  @override
  ConsumerState<BusinessFormScreen> createState() => _BusinessFormScreenState();
}

class _BusinessFormScreenState extends ConsumerState<BusinessFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController();
  String _category = 'restaurant';
  bool _isLoading = false;
  bool _isExisting = false;

  @override
  void initState() {
    super.initState();
    _loadBusiness();
  }

  void _loadBusiness() {
    final business = widget.business;
    if (business != null) {
      _isExisting = true;
      _nameController.text = business.name;
      _descriptionController.text = business.description ?? '';
      _addressController.text = business.addressLine1;
      _cityController.text = business.city;
      _phoneController.text = business.phone ?? '';
      _category = business.category;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.selectionClick();
      return;
    }

    if (_isLoading) return;
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      final service = ref.read(businessServiceProvider);
      final editing = widget.business;
      final address = _addressController.text.trim();
      final city = _cityController.text.trim();
      final data = <String, dynamic>{
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'category': _category,
        'address_line1': address,
        'city': city,
        'phone': _phoneController.text.trim(),
      };

      // Look the place up again only when the address changed. A new store
      // may fall back to this phone's position; an existing one never does.
      final moved = editing == null || address != editing.addressLine1 || city != editing.city;
      final spot = moved ? await _locate(address, city, allowDevice: editing == null) : null;
      if (spot != null) {
        data['latitude'] = spot.lat;
        data['longitude'] = spot.lng;
        if (spot.country != null) data['country'] = spot.country;
      } else if (editing == null) {
        _showError(tr('No encontramos esa dirección. Revisa la dirección y la ciudad, o activa la ubicación.'));
        return;
      }

      if (editing != null) {
        await service.updateBusiness(editing.id, data);
        refreshBusinesses(ref);
      } else {
        data.putIfAbsent('country', () => 'MX');
        final created = await service.createBusiness(data);
        refreshBusinesses(ref);
        await setActiveBusiness(ref, created.id);
      }

      if (mounted) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(editing != null ? tr('Cambios guardados') : tr('Local creado'),
                style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600)),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          ),
        );
        // Back to the profile after an edit; a new store opens its dashboard.
        if (editing != null) {
          context.pop();
        } else {
          context.go('/business');
        }
      }
    } catch (e) {
      _showError(tr('No se pudo guardar. Vuelve a intentarlo.'));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Where the business is: its address first, else this phone's position.
  Future<({double lat, double lng, String? country})?> _locate(String address, String city,
      {required bool allowDevice}) async {
    try {
      final found = await locationFromAddress([address, city].where((s) => s.isNotEmpty).join(', '));
      if (found.isNotEmpty) {
        final p = found.first;
        return (lat: p.latitude, lng: p.longitude, country: await _countryAt(p.latitude, p.longitude));
      }
    } catch (_) {}
    if (!allowDevice) return null;
    final pos = await LocationService().getCurrentPosition();
    if (pos == null) return null;
    return (lat: pos.latitude, lng: pos.longitude, country: await _countryAt(pos.latitude, pos.longitude));
  }

  Future<String?> _countryAt(double lat, double lng) async {
    try {
      final marks = await placemarkFromCoordinates(lat, lng);
      final code = marks.isEmpty ? null : marks.first.isoCountryCode;
      if (code != null && code.length == 2) return code.toUpperCase();
    } catch (_) {}
    return countryAt(lat, lng);
  }

  void _showError(String message) {
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500)),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isExisting
            ? tr('Editar negocio')
            : (ref.watch(myBusinessesProvider).valueOrNull?.isNotEmpty == true ? tr('Nuevo local') : tr('Configurar negocio'))),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo placeholder
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                      child: const Icon(Icons.store, size: 40, color: AppTheme.primaryColor),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(hintText: tr('Nombre del negocio'), prefixIcon: Icon(Icons.store)),
                validator: (v) => v == null || v.isEmpty ? tr('Obligatorio') : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(hintText: tr('Descripción'), prefixIcon: Icon(Icons.description)),
              ),
              const SizedBox(height: 16),

              // Category
              Text(tr('Categoría'), style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              for (final g in Es.categoryGroups) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 4),
                  child: Text(g.$1,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final k in g.$2)
                      ChoiceChip(
                        avatar: Icon(Es.categoryIcons[k], size: 18),
                        label: Text(Es.category(k) == tr('Negocio') ? tr('Otro') : Es.category(k)),
                        selected: _category == k,
                        onSelected: (_) => setState(() => _category = k),
                        selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),

              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(hintText: tr('Dirección'), prefixIcon: Icon(Icons.location_on)),
                validator: (v) => v == null || v.isEmpty ? tr('Obligatorio') : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _cityController,
                decoration: InputDecoration(hintText: tr('Ciudad'), prefixIcon: Icon(Icons.location_city)),
                validator: (v) => v == null || v.isEmpty ? tr('Obligatorio') : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(hintText: tr('Teléfono'), prefixIcon: Icon(Icons.phone)),
              ),
              const SizedBox(height: 32),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      // Primary action pinned in the thumb zone.
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: AppTheme.navShadow,
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: _isLoading ? null : AppTheme.primaryGradient,
                color: _isLoading ? AppTheme.primaryColor.withOpacity(0.4) : null,
                borderRadius: BorderRadius.circular(18),
                boxShadow: _isLoading ? [] : AppTheme.floatingShadow,
              ),
              child: ElevatedButton(
                onPressed: _isLoading ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(
                        _isExisting ? tr('Guardar cambios') : tr('Crear local'),
                        style: const TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
