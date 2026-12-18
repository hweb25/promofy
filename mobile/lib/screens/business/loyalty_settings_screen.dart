import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../models/business.dart';
import '../../providers/business_provider.dart';
import '../../services/loyalty_service.dart';
import '../../widgets/business_ui.dart';
import '../../widgets/loyalty_ui.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

final _overviewProvider = FutureProvider.autoDispose.family<LoyaltyOverview?, String>((ref, businessId) {
  return ref.read(loyaltyServiceProvider).overview(businessId);
});

/// "Tarjeta de sellos": the owner sets how many visits fill the card, the
/// reward and how long it lasts. Same settings as the dashboard's
/// /dashboard/loyalty page.
class LoyaltySettingsScreen extends ConsumerWidget {
  const LoyaltySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(myBusinessProvider);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: Text(tr('Tarjeta de sellos'))),
      body: active.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _Message(
          icon: Icons.wifi_off_rounded,
          title: tr('No pudimos cargar tu negocio'),
          body: tr('Revisa tu conexión e inténtalo otra vez.'),
          onRetry: () => refreshBusinesses(ref),
        ),
        data: (biz) {
          if (biz == null) {
            return _Message(
              icon: Icons.storefront_rounded,
              title: tr('Primero registra tu negocio'),
              body: tr('La tarjeta de sellos es para tu local, así que lo necesitamos dado de alta.'),
            );
          }
          final prog = ref.watch(ownerLoyaltyProvider(biz.id));
          return prog.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => _Message(
              icon: Icons.wifi_off_rounded,
              title: tr('No pudimos cargar tu tarjeta'),
              body: tr('Revisa tu conexión e inténtalo otra vez.'),
              onRetry: () => ref.invalidate(ownerLoyaltyProvider(biz.id)),
            ),
            data: (r) => r.ready
                ? _Editor(key: ValueKey(biz.id), biz: biz, initial: r.program)
                : _Message(
                    icon: Icons.hourglass_top_rounded,
                    title: tr('Ya casi está lista'),
                    body: tr('Estamos activando la tarjeta de sellos en tu cuenta. Vuelve en un rato.'),
                  ),
          );
        },
      ),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  final Business biz;
  final LoyaltyProgram? initial;
  const _Editor({super.key, required this.biz, required this.initial});

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  static const _stampChoices = [5, 6, 8, 10, 12];
  static const _dayChoices = [15, 30, 60, 90];
  static List<String> get _ideas => [tr('Un café gratis'), tr('Postre gratis'), tr('Bebida gratis'), tr('2x1 en tu siguiente visita'), tr('15% de descuento')];

  late bool _active;
  late int _stamps;
  late int _days;
  late final TextEditingController _reward;
  late final TextEditingController _terms;
  late bool _isNew;
  bool _saving = false;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _isNew = p == null;
    _active = p?.active ?? true;
    _stamps = (p?.stampsRequired ?? 8).clamp(3, 20);
    _days = (p?.rewardValidDays ?? 30).clamp(7, 365);
    _reward = TextEditingController(text: p?.rewardTitle ?? '');
    _terms = TextEditingController(text: p?.rewardDescription ?? '');
  }

  @override
  void dispose() {
    _reward.dispose();
    _terms.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_reward.text.trim().length < 2) {
      setState(() => _showError = true);
      return;
    }
    setState(() => _saving = true);
    final p = LoyaltyProgram(
      businessId: widget.biz.id,
      active: _active,
      stampsRequired: _stamps,
      rewardTitle: _reward.text.trim(),
      rewardDescription: _terms.text.trim(),
      rewardValidDays: _days,
    );
    try {
      await ref.read(loyaltyServiceProvider).saveProgram(p);
      ref.invalidate(ownerLoyaltyProvider(widget.biz.id));
      ref.invalidate(businessLoyaltyProvider(widget.biz.id));
      if (!mounted) return;
      showPromofySnack(context, _isNew ? tr('¡Listo! Tu tarjeta de sellos ya está activa') : tr('Cambios guardados'));
      setState(() => _isNew = false);
    } catch (_) {
      if (mounted) showPromofySnack(context, tr('No se pudo guardar. Inténtalo otra vez.'), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final biz = widget.biz;
    final title = _reward.text.trim();
    final preview = LoyaltyCard(
      businessId: biz.id,
      businessName: biz.name,
      logoUrl: biz.logoUrl,
      active: _active,
      stamps: (_stamps * 0.4).round(),
      required: _stamps,
      rewardTitle: title.isEmpty ? tr('Tu premio') : title,
    );

    return Column(children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AnimatedOpacity(
              opacity: _active ? 1 : 0.5,
              duration: const Duration(milliseconds: 200),
              child: LoyaltyCardView(card: preview),
            ),
            const SizedBox(height: 8),
            Center(child: Text(tr('Así la ven tus clientes'), style: Soft.label)),
            const SizedBox(height: 20),
            _Panel(
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_active ? tr('Tarjeta activa') : tr('Tarjeta en pausa'), style: _strong),
                    const SizedBox(height: 2),
                    Text(
                      _active
                          ? tr('Tus clientes juntan un sello en cada visita.')
                          : tr('Nadie junta sellos; los premios que ya ganaron siguen valiendo.'),
                      style: _soft,
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Switch.adaptive(value: _active, onChanged: (v) => setState(() => _active = v)),
              ]),
            ),
            const SizedBox(height: 12),
            _Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('Sellos para el premio'), style: _strong),
                const SizedBox(height: 2),
                Text(tr('Un sello por visita, máximo uno cada 4 horas.'), style: _soft),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final n in _stampChoices)
                    _Choice(label: '$n', selected: _stamps == n, onTap: () => setState(() => _stamps = n)),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: Text(tr('Otro número'), style: _soft)),
                  SoftIconButton(
                    icon: Icons.remove_rounded,
                    size: 36,
                    onTap: _stamps > 3 ? () => setState(() => _stamps--) : null,
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('$_stamps', textAlign: TextAlign.center, style: _strong.copyWith(fontSize: 17)),
                  ),
                  SoftIconButton(
                    icon: Icons.add_rounded,
                    size: 36,
                    onTap: _stamps < 20 ? () => setState(() => _stamps++) : null,
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            _Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('Premio'), style: _strong),
                const SizedBox(height: 2),
                Text(tr('Lo que gana tu cliente al llenar la tarjeta.'), style: _soft),
                const SizedBox(height: 12),
                TextField(
                  controller: _reward,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() => _showError = false),
                  decoration: InputDecoration(
                    hintText: tr('Ej. Un café gratis'),
                    counterText: '',
                    errorText: _showError ? tr('Escribe el premio') : null,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final idea in _ideas)
                    _Choice(
                      label: idea,
                      selected: title == idea,
                      small: true,
                      onTap: () => setState(() {
                        _reward.text = idea;
                        _showError = false;
                      }),
                    ),
                ]),
                const SizedBox(height: 14),
                TextField(
                  controller: _terms,
                  maxLength: 140,
                  maxLines: 2,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: tr('Condiciones (opcional). Ej. Bebida mediana'),
                    counterText: '',
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            _Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('Vigencia del premio'), style: _strong),
                const SizedBox(height: 2),
                Text(tr('Días que tiene tu cliente para usarlo.'), style: _soft),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final d in _dayChoices)
                    _Choice(label: tr('{0} días', [d]), selected: _days == d, onTap: () => setState(() => _days = d)),
                ]),
              ]),
            ),
            if (!_isNew) ...[
              const SizedBox(height: 24),
              Text(tr('Cómo va'), style: Soft.section),
              const SizedBox(height: 12),
              _Stats(businessId: biz.id),
            ],
            const SizedBox(height: 24),
            Text(tr('Cómo funciona'), style: Soft.section),
            const SizedBox(height: 12),
            _Step(
              n: 1,
              title: tr('Tu cliente llega'),
              body: tr('Valida un cupón de Promofy o te enseña su QR de cliente (está en Mis cupones → Tarjetas).'),
            ),
            _Step(
              n: 2,
              title: tr('Escaneas y suma un sello'),
              body: tr('Con «Validar» de siempre. El sello se agrega solo, sin papel ni sellos de goma.'),
            ),
            _Step(
              n: 3,
              title: tr('Tarjeta llena = premio'),
              body: tr('Le llega un código de premio. Cuando vuelva, lo escaneas y se lo entregas.'),
              last: true,
            ),
          ],
        ),
      ),
      SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            color: AppTheme.surfaceColor,
            border: Border(top: BorderSide(color: Soft.line)),
          ),
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                  : Text(_isNew ? tr('Activar tarjeta de sellos') : tr('Guardar cambios')),
            ),
          ),
        ),
      ),
    ]);
  }
}

const _strong = TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink);
const _soft = TextStyle(fontFamily: 'Jakarta', fontSize: 13, height: 1.35, color: AppTheme.textSecondary);

class _Panel extends StatelessWidget {
  final Widget child;
  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppTheme.softShadow,
        ),
        child: child,
      );
}

class _Choice extends StatelessWidget {
  final String label;
  final bool selected;
  final bool small;
  final VoidCallback onTap;
  const _Choice({required this.label, required this.selected, required this.onTap, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Soft.ink : Soft.grey,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: BoxConstraints(minWidth: small ? 0 : 52, minHeight: small ? 36 : 44),
          padding: EdgeInsets.symmetric(horizontal: small ? 14 : 16),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Jakarta',
              fontSize: small ? 13 : 15,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? Colors.white : Soft.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _Stats extends ConsumerWidget {
  final String businessId;
  const _Stats({required this.businessId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(_overviewProvider(businessId)).valueOrNull ?? const LoyaltyOverview();
    Widget tile(IconData icon, int value, String caption) => StatTile(
          icon: icon,
          value: '$value',
          caption: caption,
          color: Soft.blueTile,
        );
    return Column(children: [
      Row(children: [
        Expanded(child: tile(Icons.people_alt_rounded, o.members, tr('Clientes con tarjeta'))),
        const SizedBox(width: 12),
        Expanded(child: tile(Icons.verified_rounded, o.stamps30d, tr('Sellos en 30 días'))),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: tile(Icons.card_giftcard_rounded, o.rewardsIssued, tr('Premios ganados'))),
        const SizedBox(width: 12),
        Expanded(child: tile(Icons.check_circle_rounded, o.rewardsRedeemed, tr('Premios entregados'))),
      ]),
    ]);
  }
}

class _Step extends StatelessWidget {
  final int n;
  final String title;
  final String body;
  final bool last;
  const _Step({required this.n, required this.title, required this.body, this.last = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Soft.blueTile, borderRadius: BorderRadius.circular(10)),
          child: Text('$n',
              style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w700, color: Soft.accentDeep)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: _strong),
            const SizedBox(height: 2),
            Text(body, style: _soft),
          ]),
        ),
      ]),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;
  const _Message({required this.icon, required this.title, required this.body, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: Soft.blueTile, borderRadius: BorderRadius.circular(20)),
            child: Icon(icon, color: Soft.accentDeep, size: 30),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: Soft.section),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center, style: _soft),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(tr('Reintentar')),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Entry on the business profile: the card's state at a glance.
class LoyaltyEntryCard extends ConsumerWidget {
  final String businessId;
  const LoyaltyEntryCard({super.key, required this.businessId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(ownerLoyaltyProvider(businessId)).valueOrNull;
    final p = r?.program;
    final on = p != null && p.active;
    final subtitle = p == null
        ? tr('Premia a tus clientes frecuentes: un sello por visita.')
        : on
            ? tr('{0} sellos → {1}', [p.stampsRequired, p.rewardTitle])
            : tr('En pausa. Toca para activarla.');
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: AppTheme.softShadow),
      child: Material(
      color: AppTheme.surfaceColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/business/loyalty'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: on ? Soft.accent : Soft.blueTile,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.loyalty_rounded, color: on ? Colors.white : Soft.accentDeep, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(tr('Tarjeta de sellos'), style: _strong)),
                  if (on) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(tr('Activa'),
                          style: TextStyle(
                              fontFamily: 'Jakarta',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.successColor)),
                    ),
                  ],
                ]),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: _soft),
              ]),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textLight),
          ]),
        ),
      ),
      ),
    );
  }
}
