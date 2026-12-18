import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/business_page.dart';
import '../../models/ordering.dart';
import '../../providers/auth_provider.dart';
import '../../providers/business_page_provider.dart';
import '../../services/ordering_service.dart';
import '../../widgets/ordering_ui.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// Book an appointment: a service, a professional (or anyone), a day and a
/// free time. The business confirms it (or it's confirmed at once).
class BookingScreen extends ConsumerStatefulWidget {
  final String businessId;
  final String? serviceId;
  final String? promotionId;
  const BookingScreen({super.key, required this.businessId, this.serviceId, this.promotionId});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  late String? _serviceId = widget.serviceId;
  late String? _promoId = widget.promotionId;
  String? _staffId;
  late DateTime _day = _today;
  Slot? _slot;
  List<Slot>? _slots;
  bool _loadingSlots = false;
  String? _slotsError;
  int _seq = 0;
  List<StaffMember> _staff = const [];
  bool _booking = false;

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();

  static DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    _prefill();
    OrderingService.staff(widget.businessId).then((s) {
      if (mounted) setState(() => _staff = s);
    });
  }

  Future<void> _prefill() async {
    final saved = await OrderingService.remembered();
    final profile = ref.read(profileProvider).valueOrNull;
    if (!mounted) return;
    _name.text = saved['name']!.isNotEmpty ? saved['name']! : (profile?['full_name'] as String? ?? '').trim();
    _phone.text = saved['phone']!.isNotEmpty ? saved['phone']! : (profile?['phone'] as String? ?? '').trim();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadSlots() async {
    final service = _serviceId;
    if (service == null) return;
    final seq = ++_seq;
    setState(() {
      _loadingSlots = true;
      _slotsError = null;
      _slot = null;
    });
    try {
      final s = await OrderingService.slots(widget.businessId, service, _day, staffId: _staffId);
      if (!mounted || seq != _seq) return;
      setState(() {
        _slots = s;
        _loadingSlots = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _slots = const [];
        _loadingSlots = false;
        _slotsError = OrderingService.friendly(e);
      });
    }
  }

  Future<void> _book(BusinessPage b) async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (_serviceId == null) return showFlowError(context, tr('Elige un servicio'));
    if (_slot == null) return showFlowError(context, tr('Elige una hora'));
    if (name.length < 2) return showFlowError(context, tr('Escribe tu nombre'));
    if (phone.length < 7) return showFlowError(context, tr('Escribe tu teléfono para confirmar la cita'));
    setState(() => _booking = true);
    final r = await OrderingService.book(
      businessId: b.id,
      serviceId: _serviceId!,
      startsAt: _slot!.startsAt,
      staffId: _staffId,
      promotionId: _promoId,
      name: name,
      phone: phone,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
    if (!mounted) return;
    setState(() => _booking = false);
    if (!r.ok) {
      showFlowError(context, r.error ?? tr('No se pudo agendar'));
      if (r.closed) _loadSlots(); // that time was just taken
      return;
    }
    HapticFeedback.mediumImpact();
    await OrderingService.remember(name: name, phone: phone);
    if (!mounted) return;
    context.pushReplacement('/consumer/appointments/${r.id}?new=1');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(businessPageProvider(widget.businessId));
    return Scaffold(
      backgroundColor: Colors.white,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: Soft.ink)),
        error: (e, _) => _Message(
          text: e is BusinessGone ? tr('Este negocio ya no está disponible.') : tr('No pudimos cargar los servicios. Revisa tu conexión.'),
          onBack: () => context.pop(),
        ),
        data: (b) {
          if (!b.canBook) {
            return _Message(text: tr('{0} todavía no tiene citas en la app.', [b.name]), onBack: () => context.pop());
          }
          final services = b.services;
          if (_serviceId == null || !services.any((s) => s.id == _serviceId)) {
            _serviceId = services.length == 1 ? services.first.id : null;
          }
          if (_serviceId != null && _slots == null && !_loadingSlots) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _loadSlots());
          }
          return _view(b, services);
        },
      ),
    );
  }

  Widget _view(BusinessPage b, List<MenuItem> services) {
    final cur = b.currency;
    final service = services.where((s) => s.id == _serviceId).firstOrNull;
    final pros = service == null ? const <StaffMember>[] : _staff.where((s) => s.does(service.id)).toList();
    final deals = b.deals.where((d) => d.channels.contains('appointment') && d.isCurrentlyActive).toList();
    final promo = deals.where((d) => d.id == _promoId).firstOrNull;
    final autoConfirm = b.fulfillment?.autoConfirm ?? false;
    final dayFmt = DateFormat('EEE', dateLocale);
    final when = _slot == null ? null : DateFormat('EEE d MMM · HH:mm', dateLocale).format(_slot!.startsAt);

    return Column(
      children: [
        FlowTopBar(title: tr('Agendar cita'), subtitle: b.name, onBack: () => context.pop()),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              if (promo != null) ...[
                InfoNote(
                  icon: Icons.local_offer_outlined,
                  text: '${promo.discountLabel} · ${promo.title}',
                  background: Soft.blueTile,
                  color: Soft.accentDeep,
                ),
                const SizedBox(height: 18),
              ],

              // Service
              FormLabel(tr('Servicio')),
              for (final s in services)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ServiceCard(
                    item: s,
                    price: s.price == null ? null : formatMoney(s.price, cur),
                    selected: s.id == _serviceId,
                    promo: promo != null && promo.menuItemId == s.id,
                    onTap: () {
                      if (s.id == _serviceId) return;
                      setState(() {
                        _serviceId = s.id;
                        if (_staffId != null && !_staff.any((p) => p.id == _staffId && p.does(s.id))) _staffId = null;
                      });
                      _loadSlots();
                    },
                  ),
                ),

              // Professional
              if (pros.isNotEmpty) ...[
                const SizedBox(height: 14),
                FormLabel(tr('¿Con quién?')),
                SizedBox(
                  height: 96,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _ProChip(
                        name: tr('Cualquiera'),
                        subtitle: tr('El primero libre'),
                        selected: _staffId == null,
                        onTap: () {
                          setState(() => _staffId = null);
                          _loadSlots();
                        },
                      ),
                      for (final p in pros)
                        _ProChip(
                          name: p.name,
                          subtitle: p.title,
                          photo: p.photoUrl,
                          selected: _staffId == p.id,
                          onTap: () {
                            setState(() => _staffId = p.id);
                            _loadSlots();
                          },
                        ),
                    ],
                  ),
                ),
              ],

              // Day
              if (service != null) ...[
                const SizedBox(height: 14),
                FormLabel(tr('Día')),
                SizedBox(
                  height: 72,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 21,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d = _today.add(Duration(days: i));
                      final on = d == _day;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _day = d);
                          _loadSlots();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 58,
                          decoration: BoxDecoration(
                            color: on ? Soft.ink : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: on ? Soft.ink : Soft.line),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(i == 0 ? tr('Hoy') : i == 1 ? tr('Mañ.') : _cap(dayFmt.format(d).replaceAll('.', '')),
                                  style: TextStyle(
                                      fontFamily: 'Jakarta',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: on ? Colors.white70 : AppTheme.textSecondary)),
                              const SizedBox(height: 2),
                              Text('${d.day}',
                                  style: TextStyle(
                                      fontFamily: 'Jakarta',
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: on ? Colors.white : Soft.ink)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Time
                const SizedBox(height: 18),
                FormLabel(tr('Hora'), hint: '${service.durationMinutes} min'),
                if (_loadingSlots)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: Soft.ink)),
                  )
                else if ((_slots ?? const []).isEmpty)
                  InfoNote(
                    icon: Icons.event_busy_outlined,
                    text: _slotsError ?? tr('No hay horarios libres este día. Prueba otro día{0}.', [pros.isNotEmpty && _staffId != null ? tr(' u otra persona') : '']),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _slots!)
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _slot = s);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 76,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _slot == s ? Soft.ink : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _slot == s ? Soft.ink : Soft.line),
                            ),
                            child: Text(s.label,
                                style: TextStyle(
                                    fontFamily: 'Jakarta',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: _slot == s ? Colors.white : Soft.ink)),
                          ),
                        ),
                    ],
                  ),
              ],

              // Contact
              const SizedBox(height: 24),
              FormLabel(tr('Tus datos')),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: InputDecoration(hintText: tr('Tu nombre'), counterText: ''),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                maxLength: 20,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 +()-]'))],
                decoration: InputDecoration(hintText: tr('Teléfono'), counterText: ''),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notes,
                maxLength: 500,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: tr('Algo que deba saber el negocio (opcional)'), counterText: ''),
              ),

              if (deals.isNotEmpty) ...[
                const SizedBox(height: 22),
                FormLabel(tr('Promoción')),
                PillChoice<String?>(
                  value: _promoId,
                  options: [
                    (null, tr('Sin promo'), null),
                    for (final d in deals)
                      (d.id, d.title.length > 28 ? '${d.title.substring(0, 27)}…' : d.title, Icons.local_offer_outlined),
                  ],
                  onChanged: (v) => setState(() => _promoId = v),
                ),
              ],
              if (service?.price != null) ...[
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(18)),
                  child: Column(
                    children: [
                      MoneyRow(service!.name, formatMoney(service.price, cur), strong: true),
                      if (promo != null)
                        MoneyRow(promo.title, tr('Se aplica al confirmar'), icon: Icons.local_offer_outlined, color: AppTheme.successColor),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        BottomCta(
          label: when == null ? tr('Elige una hora') : tr('Agendar · {0}', [_cap(when)]),
          loading: _booking,
          note: autoConfirm
              ? tr('Tu cita queda confirmada al instante. Pagas en el negocio.')
              : tr('El negocio confirma tu cita y te avisamos. Pagas en el negocio.'),
          onTap: _slot == null ? null : () => _book(b),
        ),
      ],
    );
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _ServiceCard extends StatelessWidget {
  final MenuItem item;
  final String? price;
  final bool selected;
  final bool promo;
  final VoidCallback onTap;
  const _ServiceCard({required this.item, required this.price, required this.selected, required this.promo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? Soft.ink : Soft.line, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(item.name,
                              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
                        ),
                        if (promo) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.local_offer_rounded, size: 15, color: Soft.accent),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        '${item.durationMinutes} min',
                        if (item.description != null) item.description!,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, height: 1.35, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              if (price != null) ...[
                const SizedBox(width: 10),
                Text(price!, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
              ],
              const SizedBox(width: 10),
              Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  size: 22, color: selected ? Soft.ink : AppTheme.textLight),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProChip extends StatelessWidget {
  final String name;
  final String? subtitle;
  final String? photo;
  final bool selected;
  final VoidCallback onTap;
  const _ProChip({required this.name, this.subtitle, this.photo, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(
          width: 80,
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? Soft.ink : Colors.transparent, width: 2.5),
                ),
                child: ClipOval(
                  child: photo != null
                      ? Photo(photo, width: 48, height: 48, fallbackIcon: Icons.person_rounded)
                      : Container(
                          color: subtitle == tr('El primero libre') ? Soft.grey : Soft.blueTile,
                          alignment: Alignment.center,
                          child: subtitle == tr('El primero libre')
                              ? const Icon(Icons.groups_2_outlined, color: Soft.ink, size: 24)
                              : Text(name.characters.first.toUpperCase(),
                                  style: const TextStyle(
                                      fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: Soft.accentDeep)),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: Soft.ink)),
              if (subtitle != null)
                Text(subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 10.5, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final VoidCallback onBack;
  const _Message({required this.text, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FlowTopBar(title: tr('Agendar cita'), onBack: onBack),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, height: 1.5, color: Soft.ink)),
            ),
          ),
        ),
      ],
    );
  }
}
