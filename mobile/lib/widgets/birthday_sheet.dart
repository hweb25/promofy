import 'package:intl/intl.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/theme.dart';
import '../providers/auth_provider.dart';
import 'soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// Month names in the app's language ("diciembre", "décembre", "December"…).
List<String> get _months => [for (var m = 1; m <= 12; m++) DateFormat('MMMM', dateLocale).format(DateTime(2000, m))];
const _daysIn = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];

int? _int(dynamic v) => v is num ? v.toInt() : int.tryParse(v?.toString() ?? '');

/// "16 de diciembre", or null when the person hasn't added it.
String? birthdayLabel(Map<String, dynamic>? profile) {
  final m = _int(profile?['birthday_month']);
  final d = _int(profile?['birthday_day']);
  if (m == null || d == null || m < 1 || m > 12) return null;
  return DateFormat(dpat("d 'de' MMMM"), dateLocale).format(DateTime(2000, m, d));
}

/// The server lets people fix it within 24 h of the first save, then once a year.
bool birthdayLocked(Map<String, dynamic>? profile) {
  if (birthdayLabel(profile) == null) return false;
  final at = DateTime.tryParse(profile?['birthday_set_at']?.toString() ?? '');
  if (at == null) return false;
  final age = DateTime.now().difference(at);
  return age > const Duration(hours: 24) && age < const Duration(days: 365);
}

String _errorEs(Object e) {
  final m = e is PostgrestException ? e.message : e.toString();
  if (m.contains(tr('una vez al año'))) return tr('Solo puedes cambiar tu cumpleaños una vez al año.');
  if (m.contains(tr('no existe'))) return tr('Esa fecha no existe.');
  if (m.contains('birthday')) return tr('Esta función todavía no está activa. Intenta más tarde.');
  return tr('No se pudo guardar. Checa tu conexión.');
}

/// Asks for the day and month (no year) and saves it on the profile.
/// Returns true once it's saved.
Future<bool> askBirthday(BuildContext context, WidgetRef ref, {String? reason}) async {
  final profile = ref.read(profileProvider).valueOrNull;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _BirthdaySheet(
      reason: reason,
      month: _int(profile?['birthday_month']),
      day: _int(profile?['birthday_day']),
      save: (m, d) async {
        try {
          await ref.read(authServiceProvider).ensureProfile();
          await ref.read(authServiceProvider).updateProfile({'birthday_month': m, 'birthday_day': d});
          ref.invalidate(profileProvider);
          return null;
        } catch (e) {
          return _errorEs(e);
        }
      },
    ),
  );
  return saved == true;
}

class _BirthdaySheet extends StatefulWidget {
  final String? reason;
  final int? month;
  final int? day;
  final Future<String?> Function(int month, int day) save;
  const _BirthdaySheet({this.reason, this.month, this.day, required this.save});

  @override
  State<_BirthdaySheet> createState() => _BirthdaySheetState();
}

class _BirthdaySheetState extends State<_BirthdaySheet> {
  late int _month = (widget.month ?? DateTime.now().month).clamp(1, 12);
  late int _day = (widget.day ?? DateTime.now().day).clamp(1, 31);
  late final _monthCtrl = FixedExtentScrollController(initialItem: _month - 1);
  late final _dayCtrl = FixedExtentScrollController(initialItem: _day - 1);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _monthCtrl.dispose();
    _dayCtrl.dispose();
    super.dispose();
  }

  void _setMonth(int m) {
    setState(() {
      _month = m;
      _error = null;
      final max = _daysIn[m - 1];
      if (_day > max) {
        _day = max;
        _dayCtrl.animateToItem(max - 1, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await widget.save(_month, _day);
    if (!mounted) return;
    if (err == null) {
      HapticFeedback.lightImpact();
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int i) label,
    required ValueChanged<int> onChanged,
  }) {
    return CupertinoPicker(
      scrollController: controller,
      itemExtent: 40,
      selectionOverlay: const SizedBox.shrink(),
      onSelectedItemChanged: (i) {
        HapticFeedback.selectionClick();
        onChanged(i);
      },
      children: [
        for (var i = 0; i < count; i++)
          Center(
            child: Text(label(i),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w600, color: Soft.ink)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.cake_rounded, color: AppTheme.primaryColor),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(tr('Tu cumpleaños'), style: Soft.section)),
            ]),
            const SizedBox(height: 10),
            Text(
              widget.reason ??
                  tr('Solo día y mes. Hay negocios que te regalan algo en la semana de tu cumple. Puedes cambiarlo una vez al año.'),
              style: Soft.label,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 180,
              child: Stack(alignment: Alignment.center, children: [
                Container(
                  height: 42,
                  decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(12)),
                ),
                Row(children: [
                  Expanded(
                    flex: 2,
                    child: _wheel(
                      controller: _dayCtrl,
                      count: 31,
                      label: (i) => '${i + 1}',
                      onChanged: (i) => setState(() {
                        _error = null;
                        _day = (i + 1).clamp(1, _daysIn[_month - 1]);
                        if (i + 1 > _daysIn[_month - 1]) {
                          _dayCtrl.animateToItem(_day - 1,
                              duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
                        }
                      }),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: _wheel(
                      controller: _monthCtrl,
                      count: 12,
                      label: (i) => _months[i],
                      onChanged: (i) => _setMonth(i + 1),
                    ),
                  ),
                ]),
              ]),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.errorColor)),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : Text(tr('Guardar: {0} de {1}', [_day, _months[_month - 1]]),
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
