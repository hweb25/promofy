import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../models/business.dart';
import '../../models/promotion.dart';
import '../../providers/business_provider.dart';
import '../../providers/insights_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../widgets/business_ui.dart';
import '../../widgets/effects.dart';
import 'package:promofy/config/i18n.dart';

const _kWeek = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];

class _Template {
  final String title, desc, type, value;
  final TimeOfDay? from, to;
  final List<String>? days;
  const _Template(this.title, this.desc, this.type, this.value, {this.from, this.to, this.days});
}

final _templates = [
  _Template(tr('Happy hour 2x1'), tr('Dos bebidas por el precio de una, todas las tardes.'), 'bogo', '',
      from: TimeOfDay(hour: 17, minute: 0), to: TimeOfDay(hour: 19, minute: 0)),
  _Template(tr('20% en tu cuenta'), tr('Muestra esta oferta y obtén 20% de descuento en tu total.'), 'percentage', '20'),
  _Template(tr('Postre gratis'), tr('Postre gratis con cualquier plato fuerte.'), 'free_item', ''),
  _Template(tr('\$50 menos en tu comida'), tr('\$50 de descuento en cualquier paquete de comida.'), 'fixed', '5',
      from: TimeOfDay(hour: 12, minute: 0), to: TimeOfDay(hour: 16, minute: 0)),
  _Template(tr('Especial de fin de semana'), tr('15% de descuento en todo, solo este fin de semana.'), 'percentage', '15', days: ['saturday', 'sunday']),
  _Template(tr('3x2 en bebidas'), tr('Llévate tres bebidas y paga solo dos.'), 'three_for_two', ''),
  _Template(tr('Regalo de cumpleaños'), tr('Postre gratis en la semana de tu cumpleaños.'), 'birthday', ''),
];

final _offerKinds = [
  ('percentage', tr('% desc.')),
  ('fixed', tr('\$ desc.')),
  ('bogo', '2x1'),
  ('three_for_two', '3x2'),
  ('free_item', tr('Gratis')),
  ('birthday', tr('Cumple')),
];

/// Creates a promotion, or edits [initial] when given.
class CreatePromotionScreen extends ConsumerStatefulWidget {
  final Promotion? initial;
  const CreatePromotionScreen({super.key, this.initial});

  @override
  ConsumerState<CreatePromotionScreen> createState() => _CreatePromotionScreenState();
}

class _CreatePromotionScreenState extends ConsumerState<CreatePromotionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _value;
  late final TextEditingController _price;
  late final TextEditingController _maxTotal;
  late final TextEditingController _perUser;
  late String _type;
  late DateTime _start;
  late DateTime _end;
  TimeOfDay? _from;
  TimeOfDay? _to;
  late Set<String> _days;
  String? _imageUrl;
  bool _uploading = false;
  String? _saving; // 'draft' | 'publish'

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    String num(double? v) => v == null ? '' : (v == v.roundToDouble() ? v.round().toString() : v.toString());
    TimeOfDay? tod(String? s) {
      if (s == null || s.length < 5) return null;
      return TimeOfDay(hour: int.parse(s.substring(0, 2)), minute: int.parse(s.substring(3, 5)));
    }

    _title = TextEditingController(text: p?.title ?? '');
    _desc = TextEditingController(text: p?.description ?? '');
    _value = TextEditingController(text: num(p?.discountValue));
    _price = TextEditingController(text: num(p?.originalPrice));
    _maxTotal = TextEditingController(text: p?.maxTotalRedemptions?.toString() ?? '');
    _perUser = TextEditingController(text: (p?.maxPerUser ?? 1).toString());
    _type = p?.discountType ?? 'percentage';
    _start = p?.startsAt.toLocal() ?? DateTime.now();
    _end = p?.endsAt.toLocal() ?? DateTime.now().add(const Duration(days: 7));
    _from = tod(p?.activeTimeStart);
    _to = tod(p?.activeTimeEnd);
    _days = (p != null && p.activeDays.isNotEmpty) ? p.activeDays.toSet() : _kWeek.toSet();
    _imageUrl = p?.imageUrl;
    for (final c in [_title, _desc, _value, _price]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _desc, _value, _price, _maxTotal, _perUser]) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyTemplate(_Template t) {
    HapticFeedback.selectionClick();
    setState(() {
      _title.text = t.title;
      _desc.text = t.desc;
      _type = t.type;
      _value.text = t.value;
      _from = t.from;
      _to = t.to;
      _days = (t.days ?? _kWeek).toSet();
      if (t.type == 'birthday') _end = _start.add(const Duration(days: 365));
    });
  }

  void _chooseType(String type) {
    setState(() {
      _type = type;
      // A birthday deal runs all year: each customer uses it in their own birthday week.
      if (type == 'birthday' && !_editing && _end.difference(_start).inDays < 60) {
        _end = _start.add(const Duration(days: 365));
      }
    });
  }

  Future<void> _pickImage(Business biz) async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 82);
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      final Uint8List bytes = await file.readAsBytes();
      final ext = file.name.contains('.') ? file.name.split('.').last.toLowerCase() : 'jpg';
      final url = await ref.read(insightsServiceProvider).uploadPromoImage(biz.id, bytes, ext, file.mimeType ?? 'image/jpeg');
      setState(() => _imageUrl = url);
    } catch (e) {
      if (mounted) showPromofySnack(context, tr('No se pudo subir la imagen'), error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _save(Business biz, {required bool publish}) async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.selectionClick();
      return;
    }
    if (!_end.isAfter(_start)) return showPromofySnack(context, tr('La fecha de fin debe ser después de la de inicio'), error: true);
    if (_days.isEmpty) return showPromofySnack(context, tr('Elige al menos un día'), error: true);
    if ((_from == null) != (_to == null)) return showPromofySnack(context, tr('Pon hora de inicio y de fin, o ninguna'), error: true);

    // Only approved businesses with an accepted contract can publish (migration 018).
    if (publish && !biz.isLive) {
      return showPromofySnack(
          context, tr('Tu negocio aún no está aprobado. Guárdala como borrador: podrás publicar cuando aprobemos tu solicitud.'),
          error: true);
    }

    // Plan limit on live promotions
    if (publish && widget.initial?.status != 'active') {
      final promos = ref.read(businessPromotionsProvider(biz.id)).valueOrNull ?? const [];
      final live = promos.where((p) => effectivePromoStatus(p) == 'active').length;
      final limit = AppConfig.tierPromotionLimits[biz.subscriptionTier] ?? 1;
      if (live >= limit) {
        return showPromofySnack(context, tr('Tu plan {0} permite {1} promocion{2} activa{3}. Guárdala como borrador o mejora tu plan.', [AppConfig.tierName(biz.subscriptionTier), limit, limit == 1 ? '' : 'es', limit == 1 ? '' : 's']),
            error: true);
      }
    }

    HapticFeedback.mediumImpact();
    setState(() => _saving = publish ? 'publish' : 'draft');
    final data = <String, dynamic>{
      'business_id': biz.id,
      'title': _title.text.trim(),
      'description': _desc.text.trim(),
      'discount_type': _type,
      'discount_value': double.tryParse(_value.text),
      'original_price': double.tryParse(_price.text),
      'starts_at': _start.toUtc().toIso8601String(),
      'ends_at': _end.toUtc().toIso8601String(),
      'active_time_start': _from == null ? null : _fmt(_from!),
      'active_time_end': _to == null ? null : _fmt(_to!),
      'active_days': _kWeek.where(_days.contains).toList(),
      'max_total_redemptions': int.tryParse(_maxTotal.text),
      'max_per_user': (int.tryParse(_perUser.text) ?? 1).clamp(1, 999),
      'image_url': _imageUrl,
      'status': publish ? 'active' : (widget.initial?.status == 'active' ? 'paused' : 'draft'),
    };

    try {
      final service = ref.read(promotionServiceProvider);
      if (_editing) {
        await service.updatePromotion(widget.initial!.id, data);
      } else {
        await service.createPromotion(data);
      }
      HapticFeedback.heavyImpact();
      ref.invalidate(businessPromotionsProvider(biz.id));
      if (!mounted) return;
      showPromofySnack(context, publish ? (_editing ? tr('Cambios publicados') : tr('¡Promoción publicada!')) : tr('Guardada como borrador'));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      showPromofySnack(
          context,
          msg.contains('business_not_live') || msg.contains('aún no está aprobado')
              ? tr('Tu negocio aún no está aprobado. Guárdala como borrador: podrás publicar cuando aprobemos tu solicitud.')
              : msg.contains('discount_type') || msg.contains('menu_item')
                  ? tr('Este tipo de oferta todavía no está activo. Intenta más tarde o elige otro.')
                  : tr('No se pudo guardar la promoción. Vuelve a intentarlo.'),
          error: true);
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final biz = ref.watch(myBusinessProvider).valueOrNull;
    final showValue = _type == 'percentage' || _type == 'fixed' || _type == 'birthday';

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: Text(_editing ? tr('Editar promoción') : tr('Nueva promoción'))),
      body: biz == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  // Live preview
                  _Preview(
                    biz: biz,
                    title: _title.text,
                    desc: _desc.text,
                    offer: Promotion(
                      id: '',
                      businessId: biz.id,
                      title: _title.text,
                      description: '',
                      discountType: _type,
                      discountValue: double.tryParse(_value.text),
                      originalPrice: double.tryParse(_price.text),
                      startsAt: _start,
                      endsAt: _end,
                    ),
                    imageUrl: _imageUrl,
                  ),
                  const SizedBox(height: 18),

                  if (!_editing) ...[
                    _Label(tr('Empieza con una plantilla')),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: _templates
                            .map((t) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: PressableScale(
                                    onTap: () => _applyTemplate(t),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(t.title,
                                          style: const TextStyle(
                                              fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primaryColor)),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  _Card(children: [
                    _Label(tr('Título')),
                    TextFormField(
                      controller: _title,
                      maxLength: 60,
                      decoration: InputDecoration(hintText: tr('ej. Happy hour 2x1'), counterText: ''),
                      validator: (v) => v == null || v.trim().isEmpty ? tr('Agrega un título') : null,
                    ),
                    const SizedBox(height: 14),
                    _Label(tr('Descripción')),
                    TextFormField(
                      controller: _desc,
                      maxLines: 3,
                      maxLength: 240,
                      decoration: InputDecoration(hintText: tr('¿Qué recibe el cliente?')),
                      validator: (v) => v == null || v.trim().isEmpty ? tr('Agrega una descripción') : null,
                    ),
                    const SizedBox(height: 6),
                    _Label(tr('Imagen')),
                    PressableScale(
                      onTap: _uploading ? null : () => _pickImage(biz),
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppTheme.inputFill,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.dividerColor),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          if (_uploading)
                            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor))
                          else
                            Icon(_imageUrl == null ? Icons.add_photo_alternate_rounded : Icons.swap_horiz_rounded, color: AppTheme.primaryColor),
                          const SizedBox(width: 8),
                          Text(
                            _uploading ? tr('Subiendo…') : _imageUrl == null ? tr('Agregar foto') : tr('Cambiar foto'),
                            style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                          ),
                          if (_imageUrl != null && !_uploading) ...[
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: () => setState(() => _imageUrl = null),
                              child: Text(tr('Quitar'),
                                  style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, color: AppTheme.errorColor)),
                            ),
                          ],
                        ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),

                  _Card(children: [
                    _Label(tr('Oferta')),
                    for (final row in [_offerKinds.sublist(0, 3), _offerKinds.sublist(3)])
                    Padding(
                      padding: EdgeInsets.only(bottom: row.first.$1 == 'percentage' ? 8 : 0),
                      child: Row(children: [
                      for (final o in row)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: o == row.last ? 0 : 8),
                            child: PressableScale(
                              onTap: () => _chooseType(o.$1),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _type == o.$1 ? kInk : AppTheme.inputFill,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(o.$2,
                                    style: TextStyle(
                                      fontFamily: 'Jakarta',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _type == o.$1 ? Colors.white : AppTheme.textSecondary,
                                    )),
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    if (_type == 'birthday' || _type == 'three_for_two')
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Icon(_type == 'birthday' ? Icons.cake_rounded : Icons.local_offer_rounded,
                              size: 18, color: AppTheme.primaryColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _type == 'birthday'
                                  ? tr('Tus clientes la pueden usar desde 7 días antes hasta 7 días después de su cumpleaños, una vez al año. Verás la fecha al escanear el cupón.')
                                  : tr('El cliente se lleva tres y paga dos. Pon el precio de uno para que vea cuánto ahorra.'),
                              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, height: 1.35, color: AppTheme.textPrimary),
                            ),
                          ),
                        ]),
                      ),
                    const SizedBox(height: 14),
                    Row(children: [
                      if (showValue) ...[
                        Expanded(
                          child: TextFormField(
                            controller: _value,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: _type == 'fixed' ? tr('Descuento \$') : tr('Descuento %'),
                              hintText: _type == 'birthday' ? tr('Vacío = gratis') : null,
                            ),
                            validator: (v) {
                              if (_type == 'birthday' && (v ?? '').trim().isEmpty) return null;
                              final d = double.tryParse(v ?? '');
                              if (d == null || d <= 0) return tr('Escribe una cantidad');
                              if ((_type == 'percentage' || _type == 'birthday') && d > 100) return tr('Máximo 100%');
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: TextFormField(
                          controller: _price,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(labelText: tr('Precio normal'), hintText: tr('Opcional')),
                        ),
                      ),
                    ]),
                  ]),
                  const SizedBox(height: 14),

                  _Card(children: [
                    _Label(tr('Horario')),
                    Row(children: [
                      Expanded(
                        child: _PickerTile(
                          label: tr('Empieza'),
                          value: DateFormat('d MMM, HH:mm').format(_start),
                          icon: Icons.calendar_today_rounded,
                          onTap: () async {
                            final d = await _pickDateTime(_start, DateTime.now().subtract(const Duration(days: 1)));
                            if (d != null) setState(() => _start = d);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PickerTile(
                          label: tr('Termina'),
                          value: DateFormat('d MMM, HH:mm').format(_end),
                          icon: Icons.event_rounded,
                          onTap: () async {
                            final d = await _pickDateTime(_end, _start);
                            if (d != null) setState(() => _end = d);
                          },
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: _Label(tr('Días activos'))),
                      GestureDetector(
                        onTap: () => setState(() => _days = _kWeek.toSet()),
                        child: Text(tr('Todos los días'),
                            style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primaryColor)),
                      ),
                    ]),
                    Row(
                      children: _kWeek.map((d) {
                        final on = _days.contains(d);
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: d == 'sunday' ? 0 : 6),
                            child: PressableScale(
                              onTap: () => setState(() => on ? _days.remove(d) : _days.add(d)),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: on ? AppTheme.primaryGradient : null,
                                  color: on ? null : AppTheme.inputFill,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(d.substring(0, 1).toUpperCase() + d.substring(1, 2),
                                    style: TextStyle(
                                        fontFamily: 'Jakarta',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: on ? Colors.white : AppTheme.textLight)),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: _Label(tr('Horario diario'))),
                      if (_from != null)
                        GestureDetector(
                          onTap: () => setState(() {
                            _from = null;
                            _to = null;
                          }),
                          child: Text(tr('Todo el día'),
                              style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primaryColor)),
                        ),
                    ]),
                    Row(children: [
                      Expanded(
                        child: _PickerTile(
                          label: tr('Desde'),
                          value: _from?.format(context) ?? tr('Todo el día'),
                          icon: Icons.access_time_rounded,
                          onTap: () async {
                            final t = await showTimePicker(context: context, initialTime: _from ?? const TimeOfDay(hour: 9, minute: 0));
                            if (t != null) setState(() => _from = t);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PickerTile(
                          label: tr('Hasta'),
                          value: _to?.format(context) ?? '—',
                          icon: Icons.access_time_filled_rounded,
                          onTap: () async {
                            final t = await showTimePicker(context: context, initialTime: _to ?? const TimeOfDay(hour: 22, minute: 0));
                            if (t != null) setState(() => _to = t);
                          },
                        ),
                      ),
                    ]),
                  ]),
                  const SizedBox(height: 14),

                  _Card(children: [
                    _Label(tr('Límites')),
                    Row(children: [
                      Expanded(
                        child: TextFormField(
                          controller: _maxTotal,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: tr('Total'), hintText: tr('Sin límite')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _perUser,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: tr('Por cliente')),
                        ),
                      ),
                    ]),
                  ]),
                ],
              ),
            ),
      bottomNavigationBar: biz == null
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: AppTheme.navShadow,
              ),
              child: SafeArea(
                child: Row(children: [
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 54,
                      child: OutlinedButton(
                        onPressed: _saving != null || _uploading ? null : () => _save(biz, publish: false),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          side: const BorderSide(color: AppTheme.dividerColor, width: 1.5),
                          foregroundColor: AppTheme.textPrimary,
                        ),
                        child: _saving == 'draft'
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(widget.initial?.status == 'active' ? tr('Pausar') : tr('Borrador')),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 54,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: AppTheme.floatingShadow,
                        ),
                        child: ElevatedButton.icon(
                          onPressed: _saving != null || _uploading ? null : () => _save(biz, publish: true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: EdgeInsets.zero,
                          ),
                          icon: _saving == 'publish'
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 20),
                          label: Text(
                            widget.initial?.status == 'active' ? tr('Guardar') : tr('Publicar'),
                            style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }

  Future<DateTime?> _pickDateTime(DateTime initial, DateTime first) async {
    final d = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return null;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    final tt = t ?? TimeOfDay.fromDateTime(initial);
    return DateTime(d.year, d.month, d.day, tt.hour, tt.minute);
  }
}

// ── Pieces ────────────────────────────────────────────────────────────────────
class _Preview extends StatelessWidget {
  final Business biz;
  final String title;
  final String desc;
  final Promotion offer;
  final String? imageUrl;
  const _Preview({required this.biz, required this.title, required this.desc, required this.offer, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [kInk, kInk2], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(tr('VISTA PREVIA'),
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.5))),
          const Spacer(),
          Icon(Icons.phone_iphone_rounded, size: 14, color: Colors.white.withOpacity(0.5)),
        ]),
        const SizedBox(height: 10),
        // Push notification
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(gradient: AppTheme.primaryGradient, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.local_offer_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title.isEmpty ? tr('Título de tu promoción') : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                Text(tr('{0} · cerca', [biz.name]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 11, color: AppTheme.textSecondary)),
              ]),
            ),
            const Text('ahora', style: TextStyle(fontFamily: 'Jakarta', fontSize: 10, color: AppTheme.textLight)),
          ]),
        ),
        const SizedBox(height: 10),
        // Card
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            PromoBanner(imageUrl: imageUrl, offer: offer.discountLabel == offer.title ? tr('OFERTA') : offer.discountLabel, height: 110,
                radius: const BorderRadius.vertical(top: Radius.circular(18))),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title.isEmpty ? tr('Título de tu promoción') : title,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                const SizedBox(height: 2),
                Text(desc.isEmpty ? tr('Describe tu oferta para que tus clientes sepan qué reciben.') : desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
                if (offer.discountedPriceLabel != null && offer.originalPriceLabel != null) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    Text(offer.originalPriceLabel!,
                        style: const TextStyle(
                            fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textLight, decoration: TextDecoration.lineThrough)),
                    const SizedBox(width: 8),
                    Text(offer.discountedPriceLabel!,
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.secondaryColor)),
                  ]),
                ],
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.surfaceColor, borderRadius: BorderRadius.circular(22), boxShadow: AppTheme.softShadow),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text.toUpperCase(),
          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: AppTheme.textLight)),
    );
  }
}

class _PickerTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  const _PickerTile({required this.label, required this.value, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.inputFill, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 11, color: AppTheme.textSecondary)),
          const SizedBox(height: 4),
          Row(children: [
            Icon(icon, size: 14, color: AppTheme.primaryColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
            ),
          ]),
        ]),
      ),
    );
  }
}
