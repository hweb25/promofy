import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/supabase_service.dart';
import '../../config/es.dart';
import '../../providers/prefs_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../widgets/soft_ui.dart';

/// Two quick steps after sign-up: choose your city, then what you like.
/// The home, map and alerts then only show deals that match.
class SetupScreen extends ConsumerStatefulWidget {
  final bool editing;
  const SetupScreen({super.key, this.editing = false});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  int _step = 0;
  String? _city;
  final Set<String> _interests = {};
  String _query = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final prefs = UserPrefs.current;
    _city = prefs.city;
    _interests.addAll(prefs.interests);
  }

  Future<void> _finish() async {
    // No real session (e.g. the email isn't confirmed yet): sign in first.
    if (SupabaseService.auth.currentSession == null) {
      await saveUserPrefs(city: _city!, interests: _interests.toList());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Guardado. Inicia sesión para ver tus ofertas.', style: TextStyle(fontFamily: 'Poppins')),
        behavior: SnackBarBehavior.floating,
      ));
      context.go('/auth/login');
      return;
    }
    setState(() => _saving = true);
    try {
      await saveUserPrefs(city: _city!, interests: _interests.toList());
      ref.invalidate(userPrefsProvider);
      ref.invalidate(nearbyPromotionsProvider);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      if (widget.editing && context.canPop()) {
        context.pop();
      } else {
        context.go('/consumer');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo guardar. Revisa tu conexión.', style: TextStyle(fontFamily: 'Poppins')),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGo = _step == 0 ? _city != null : _interests.isNotEmpty;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: Soft.skyGradient),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Row(
                    children: [
                      if (_step == 1 || widget.editing)
                        SoftIconButton(
                          icon: Icons.chevron_left_rounded,
                          background: Colors.white.withOpacity(0.5),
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
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_step == 0 ? '¿En qué ciudad\nestás?' : '¿Qué se te\nantoja?',
                          style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 32,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              color: Soft.ink)),
                      const SizedBox(height: 8),
                      Text(
                          _step == 0
                              ? 'Te mostraremos las ofertas de tu ciudad.'
                              : 'Elige uno o más. Solo verás y recibirás alertas de lo que elijas.',
                          style: TextStyle(fontFamily: 'Poppins', fontSize: 14, color: Soft.ink.withOpacity(0.6))),
                    ],
                  ),
                ).animate(key: ValueKey(_step)).fadeIn(duration: 300.ms).slideX(begin: 0.06, end: 0),
                const SizedBox(height: 18),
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
                        backgroundColor: Soft.ink,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.white.withOpacity(0.6),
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
                                  ? 'Continuar'
                                  : (widget.editing ? 'Guardar' : 'Ver mis ofertas'),
                              style: const TextStyle(
                                  fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cities() {
    final q = _query.toLowerCase();
    final list = mexicanCities
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q) || c.state.toLowerCase().contains(q))
        .toList();
    return Column(
      key: const ValueKey('cities'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Buscar ciudad',
              prefixIcon: const Icon(Icons.search_rounded, color: Soft.ink),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              enabledBorder:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              focusedBorder:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
            ),
          ),
        ),
        const SizedBox(height: 12),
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
                  color: selected ? Soft.ink : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _city = c.name);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: selected ? Colors.white.withOpacity(0.15) : Soft.blueTile,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(Icons.location_city_rounded,
                                size: 20, color: selected ? Colors.white : Soft.ink),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name,
                                    style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: selected ? Colors.white : Soft.ink)),
                                Text(c.state,
                                    style: TextStyle(
                                        fontFamily: 'Poppins',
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

  Widget _interestGrid() {
    final keys = Es.categories.keys.toList();
    return GridView.builder(
      key: const ValueKey('interests'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.15,
      ),
      itemCount: keys.length,
      itemBuilder: (_, i) {
        final k = keys[i];
        final on = _interests.contains(k);
        return AnimatedScale(
          duration: const Duration(milliseconds: 160),
          scale: on ? 1.0 : 0.97,
          child: Material(
            color: on ? Soft.ink : Colors.white,
            borderRadius: BorderRadius.circular(26),
            child: InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => on ? _interests.remove(k) : _interests.add(k));
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: on ? Colors.white.withOpacity(0.15) : Soft.blueTile,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Es.categoryIcons[k], color: on ? Colors.white : Soft.ink),
                        ),
                        const Spacer(),
                        Icon(on ? Icons.check_circle_rounded : Icons.circle_outlined,
                            color: on ? Colors.white : Soft.muted),
                      ],
                    ),
                    const Spacer(),
                    Text(Es.categories[k]!,
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: on ? Colors.white : Soft.ink)),
                  ],
                ),
              ),
            ),
          ),
        ).animate().fadeIn(delay: (40 * i).ms, duration: 250.ms);
      },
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
              color: i == step ? Soft.ink : Soft.ink.withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
