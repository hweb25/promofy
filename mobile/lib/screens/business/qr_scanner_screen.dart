import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../config/theme.dart';
import '../../providers/business_provider.dart';
import '../../providers/insights_provider.dart';
import '../../services/insights_service.dart';
import '../../services/promotion_service.dart';
import '../../widgets/business_ui.dart';
import '../../widgets/effects.dart';
import '../../widgets/person_avatar.dart';

enum _Stage { scanning, checking, found, redeeming, success, error }

/// Scan (or type) a customer's code → review the offer → confirm the redemption.
class QrScannerScreen extends ConsumerStatefulWidget {
  final String? initialCode;
  const QrScannerScreen({super.key, this.initialCode});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );
  _Stage _stage = _Stage.scanning;
  BusinessRedemption? _found;
  String? _activeBizId;
  CustomerCard? _customer;
  String _code = '';
  String _error = '';
  bool _torch = false;

  @override
  void initState() {
    super.initState();
    final c = widget.initialCode;
    if (c != null && c.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _lookup(c));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_stage != _Stage.scanning) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null) return;
    HapticFeedback.selectionClick();
    _lookup(raw);
  }

  Future<void> _lookup(String raw) async {
    final code = extractRedemptionCode(raw);
    if (code.isEmpty) return;
    _controller.stop();
    setState(() {
      _stage = _Stage.checking;
      _code = code;
    });
    try {
      final biz = ref.read(myBusinessProvider).valueOrNull ?? await ref.read(myBusinessProvider.future);
      if (biz == null) throw Exception('no business');
      _activeBizId = biz.id;
      final r = await ref.read(insightsServiceProvider).lookupCode(code);
      if (!mounted) return;
      if (r == null) {
        _fail('No encontramos el código "$code" en tus negocios. Revísalo y vuelve a intentar.');
      } else if (r.status == 'redeemed') {
        _fail('Este código ya se usó${r.redeemedAt != null ? ' el ${DateFormat('d MMM, HH:mm').format(r.redeemedAt!)}' : ''}.');
      } else if (r.effectiveStatus == 'expired') {
        _fail('Este código expiró. Pide al cliente que canjee la oferta de nuevo en la app.');
      } else {
        HapticFeedback.mediumImpact();
        setState(() {
          _found = r;
          _customer = null;
          _stage = _Stage.found;
        });
        final card = await ref.read(insightsServiceProvider).customerCard(r.id);
        if (mounted && _found?.id == r.id && card != null) setState(() => _customer = card);
      }
    } catch (_) {
      _fail('No se pudo revisar el código. Vuelve a intentarlo.');
    }
  }

  Future<void> _confirm() async {
    final r = _found;
    final biz = ref.read(myBusinessProvider).valueOrNull;
    if (r == null || biz == null) return;
    // Validate against the coupon's own store: it can be any of this owner's.
    final storeId = r.businessId.isNotEmpty ? r.businessId : biz.id;
    setState(() => _stage = _Stage.redeeming);
    try {
      final res = await PromotionService().validateRedemption(code: r.code, businessId: storeId);
      if (!mounted) return;
      if (res['success'] == true) {
        HapticFeedback.heavyImpact();
        setState(() => _stage = _Stage.success);
        ref.invalidate(businessRedemptionsProvider(storeId));
        if (storeId != biz.id) ref.invalidate(businessRedemptionsProvider(biz.id));
      } else {
        _fail(res['error']?.toString() ?? 'No se pudo aplicar este código.');
      }
    } catch (_) {
      _fail('No se pudo validar el código. Vuelve a intentarlo.');
    }
  }

  void _fail(String msg) {
    HapticFeedback.heavyImpact();
    if (!mounted) return;
    setState(() {
      _error = msg;
      _stage = _Stage.error;
    });
  }

  void _reset() {
    setState(() {
      _stage = _Stage.scanning;
      _found = null;
      _customer = null;
      _code = '';
    });
    _controller.start();
  }

  @override
  Widget build(BuildContext context) {
    final scanning = _stage == _Stage.scanning || _stage == _Stage.checking;
    return Scaffold(
      backgroundColor: kInk,
      body: scanning ? _buildScanner() : _buildResult(),
    );
  }

  // ── Camera view ─────────────────────────────────────────────────────────────
  Widget _buildScanner() {
    const box = 260.0;
    return Stack(children: [
      Positioned.fill(child: MobileScanner(controller: _controller, onDetect: _onDetect)),
      // Dimmed frame with a clear window
      Positioned.fill(
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.55), BlendMode.srcOut),
          child: Stack(children: [
            Container(decoration: const BoxDecoration(color: Colors.black, backgroundBlendMode: BlendMode.dstOut)),
            Center(
              child: Container(width: box, height: box, decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(28))),
            ),
          ]),
        ),
      ),
      Center(
        child: SizedBox(
          width: box,
          height: box,
          child: Stack(children: [
            ..._corners(),
            if (_stage == _Stage.scanning)
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [BoxShadow(color: Colors.white.withOpacity(0.7), blurRadius: 12)],
                  ),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(begin: 12, end: box - 15, duration: 1600.ms, curve: Curves.easeInOut),
              ),
          ]),
        ),
      ),
      // Top bar
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(children: [
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Validar un código', style: TextStyle(fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
                Text('Escanea el código QR del cliente', style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Colors.white70)),
              ]),
            ),
            _RoundButton(
              icon: _torch ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              active: _torch,
              onTap: () {
                _controller.toggleTorch();
                setState(() => _torch = !_torch);
              },
            ),
          ]),
        ),
      ),
      // Bottom
      Positioned(
        left: 20,
        right: 20,
        bottom: 24,
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_stage == _Stage.checking)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                  const SizedBox(width: 10),
                  Text('Revisando $_code…', style: const TextStyle(fontFamily: 'Jakarta', color: Colors.white, fontWeight: FontWeight.w600)),
                ]),
              ),
            _TodayStrip(),
            const SizedBox(height: 12),
            PressableScale(
              onTap: _stage == _Stage.scanning ? _showManualEntry : null,
              child: Container(
                height: 54,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.keyboard_rounded, color: kInk),
                  SizedBox(width: 8),
                  Text('Escribir el código', style: TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  List<Widget> _corners() {
    const s = 34.0, w = 4.0;
    const c = AppTheme.primaryColor;
    BorderSide side() => const BorderSide(color: c, width: w);
    return [
      Positioned(top: 0, left: 0, child: Container(width: s, height: s, decoration: BoxDecoration(border: Border(top: side(), left: side()), borderRadius: const BorderRadius.only(topLeft: Radius.circular(28))))),
      Positioned(top: 0, right: 0, child: Container(width: s, height: s, decoration: BoxDecoration(border: Border(top: side(), right: side()), borderRadius: const BorderRadius.only(topRight: Radius.circular(28))))),
      Positioned(bottom: 0, left: 0, child: Container(width: s, height: s, decoration: BoxDecoration(border: Border(bottom: side(), left: side()), borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(28))))),
      Positioned(bottom: 0, right: 0, child: Container(width: s, height: s, decoration: BoxDecoration(border: Border(bottom: side(), right: side()), borderRadius: const BorderRadius.only(bottomRight: Radius.circular(28))))),
    ];
  }

  // ── Review / result ─────────────────────────────────────────────────────────
  Widget _buildResult() {
    final r = _found;
    final ok = _stage == _Stage.success;
    final err = _stage == _Stage.error;
    final review = _stage == _Stage.found || _stage == _Stage.redeeming;

    final Color tone = ok ? AppTheme.successColor : err ? AppTheme.errorColor : AppTheme.primaryColor;
    final IconData icon = ok ? Icons.check_rounded : err ? Icons.close_rounded : Icons.confirmation_number_rounded;
    final String heading = ok ? '¡Promoción aplicada!' : err ? 'No se puede validar' : 'Código válido';

    return Container(
      color: AppTheme.backgroundColor,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(onPressed: _reset, icon: const Icon(Icons.arrow_back_rounded)),
            ),
            const Spacer(),
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tone,
                boxShadow: [BoxShadow(color: tone.withOpacity(0.4), blurRadius: 40, spreadRadius: 4)],
              ),
              child: Icon(icon, size: 60, color: Colors.white),
            ).animate(key: ValueKey(_stage)).scale(begin: const Offset(0.4, 0.4), duration: 550.ms, curve: Curves.elasticOut).fadeIn(duration: 200.ms),
            const SizedBox(height: 24),
            Text(heading, style: TextStyle(fontFamily: 'Jakarta', fontSize: 28, fontWeight: FontWeight.w700, color: err ? AppTheme.errorColor : AppTheme.textPrimary)),
            const SizedBox(height: 8),
            if (ok)
              const Text('Aplica la oferta en la cuenta del cliente.\nSu cupón ya aparece como usado.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 15, color: AppTheme.textSecondary, height: 1.4)),
            if (review)
              const Text('Comprueba que el nombre y la foto coinciden\ncon el cupón del cliente, y confirma.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 15, color: AppTheme.textSecondary, height: 1.4)),
            if (err)
              Text(_error, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, color: AppTheme.textSecondary, height: 1.4)),
            if (r != null && !err) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: AppTheme.surfaceColor, borderRadius: BorderRadius.circular(22), boxShadow: AppTheme.softShadow),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _CustomerHeader(r: r, card: _customer),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: Color(0xFFE9EBEF)),
                  const SizedBox(height: 12),
                  Text(r.promotionTitle, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                  const SizedBox(height: 8),
                  _InfoRow(icon: Icons.tag_rounded, label: 'Código', value: r.code, mono: true),
                  if (r.businessName != null && r.businessId != _activeBizId)
                    _InfoRow(icon: Icons.storefront_rounded, label: 'Negocio', value: r.businessName!),
                  if (review)
                    _InfoRow(
                      icon: Icons.timer_outlined,
                      label: 'Vence',
                      value: _expiresText(r.expiresAt),
                    ),
                  if (ok) _InfoRow(icon: Icons.check_circle_rounded, label: 'Aplicada', value: DateFormat('d MMM, HH:mm', 'es').format(DateTime.now())),
                ]),
              ).animate().fadeIn(delay: 150.ms, duration: 300.ms).slideY(begin: 0.1, end: 0),
            ],
            const Spacer(),
            if (review)
              SizedBox(
                width: double.infinity,
                height: 58,
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: AppTheme.actionGradient, borderRadius: BorderRadius.circular(18)),
                  child: ElevatedButton.icon(
                    onPressed: _stage == _Stage.redeeming ? null : _confirm,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
                    icon: _stage == _Stage.redeeming
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : const Icon(Icons.check_circle_rounded, color: Colors.white),
                    label: const Text('Aplicar promoción',
                        style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _reset,
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: Text(ok ? 'Siguiente cliente' : 'Reintentar'),
                ),
              ),
            const SizedBox(height: 8),
            TextButton(onPressed: () => context.go('/business'), child: const Text('Volver al inicio')),
          ]),
        ),
      ),
    );
  }

  void _showManualEntry() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Escribe el código', style: TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          const Text('8 caracteres, aparece bajo el QR en la app del cliente.',
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), LengthLimitingTextInputFormatter(12)],
            decoration: const InputDecoration(hintText: 'A1B2C3D4'),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 26, letterSpacing: 6, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
            onSubmitted: (v) {
              Navigator.pop(ctx);
              _lookup(v);
            },
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _lookup(ctrl.text);
              },
              child: const Text('Revisar código'),
            ),
          ),
        ]),
      ),
    );
  }
}

class _TodayStrip extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final biz = ref.watch(myBusinessProvider).valueOrNull;
    if (biz == null) return const SizedBox.shrink();
    final list = ref.watch(businessRedemptionsProvider(biz.id)).valueOrNull ?? const <BusinessRedemption>[];
    final now = DateTime.now();
    final today = list.where((r) => r.status == 'redeemed' && r.redeemedAt != null && DateUtils.isSameDay(r.redeemedAt, now)).length;
    final waiting = list.where((r) => r.effectiveStatus == 'claimed').length;
    Widget pill(String v, String l, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Text(v, style: TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: c)),
              Text(l, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 11, color: Colors.white70)),
            ]),
          ),
        );
    return Row(children: [
      pill('$today', 'Validados hoy', AppTheme.secondaryColor),
      const SizedBox(width: 10),
      pill('$waiting', 'Pendientes', AppTheme.accentLight),
    ]);
  }
}

/// The person redeeming: photo and short name from their account, so staff
/// can check they match the coupon on the customer's phone.
class _CustomerHeader extends StatelessWidget {
  final BusinessRedemption r;
  final CustomerCard? card;
  const _CustomerHeader({required this.r, this.card});

  @override
  Widget build(BuildContext context) {
    final name = card?.name ?? r.customerName;
    final photo = card?.avatarUrl ?? r.customerAvatarUrl;
    final meta = <String>[
      if (card?.memberSince != null) 'Cliente desde ${DateFormat('MMM yyyy', 'es').format(card!.memberSince!)}',
      if (card != null)
        card!.previousVisits == 0
            ? 'Primera visita'
            : card!.previousVisits == 1
                ? '1 visita anterior'
                : '${card!.previousVisits} visitas anteriores',
    ];
    final header = Row(children: [
      PersonAvatar(name: name, url: photo, size: 52),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary, letterSpacing: -0.3)),
          if (meta.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(meta.join(' · '),
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
            ),
        ]),
      ),
    ]);
    final bday = card?.birthday;
    if (bday == null) return header;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      header,
      Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.cake_rounded, size: 20, color: AppTheme.primaryColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Cupón de cumpleaños. ', style: TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: 'Su cumple es el $bday. Si quieres, pide una identificación para confirmarlo.'),
              ]),
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, height: 1.35, color: AppTheme.textPrimary),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool mono;
  const _InfoRow({required this.icon, required this.label, required this.value, this.mono = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(children: [
        Icon(icon, size: 16, color: AppTheme.textLight),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
        const Spacer(),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: mono ? 'monospace' : 'Jakarta',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
                letterSpacing: mono ? 2 : 0,
              )),
        ),
      ]),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _RoundButton({required this.icon, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(color: active ? AppTheme.accentColor : Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}

String _expiresText(DateTime at) {
  final left = at.difference(DateTime.now());
  if (left.inHours >= 24) return '${DateFormat('d MMM, HH:mm', 'es').format(at)} (en ${left.inDays} d)';
  if (left.inHours >= 1) return '${DateFormat('HH:mm').format(at)} (en ${left.inHours} h)';
  return '${DateFormat('HH:mm').format(at)} (en ${left.inMinutes.clamp(0, 59)} min)';
}
