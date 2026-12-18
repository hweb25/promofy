import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'strings.dart';
import 'theme.dart';

/// App languages. The texts in the code are the Mexican Spanish ones; the
/// others come from [kStrings] (strings.dart), keyed by that Spanish text.
enum AppLang {
  es('es', 'Español', 'México'),
  en('en', 'English', 'English'),
  fr('fr', 'Français', 'Français'),
  ar('ar', 'العربية', 'Arabic');

  const AppLang(this.code, this.name, this.hint);
  final String code;
  final String name;
  final String hint;

  bool get rtl => this == AppLang.ar;
  Locale get locale => this == AppLang.es ? const Locale('es', 'MX') : Locale(code);

  static AppLang? fromCode(String? code) {
    for (final l in AppLang.values) {
      if (l.code == code) return l;
    }
    return null;
  }
}

/// The language in use. Read it anywhere; change it with [setAppLang].
final appLangNotifier = ValueNotifier<AppLang>(AppLang.es);
AppLang get appLang => appLangNotifier.value;

const _prefsKey = 'app_lang';
const _manualKey = 'app_lang_manual';

/// True once the person picked a language themselves; then the zone no longer
/// changes it.
bool _manual = false;

/// Picks the saved language, or the phone's on first launch (French, Arabic
/// or English phones get theirs; anything else gets Spanish).
Future<void> initAppLang() async {
  AppLang? lang;
  try {
    final sp = await SharedPreferences.getInstance();
    lang = AppLang.fromCode(sp.getString(_prefsKey));
    _manual = sp.getBool(_manualKey) ?? false;
  } catch (_) {}
  lang ??= AppLang.fromCode(WidgetsBinding.instance.platformDispatcher.locale.languageCode) ?? AppLang.es;
  await _apply(lang);
}

/// Sets the language. [manual] is true when the person chose it (the picker);
/// the zone rules below never override that choice.
Future<void> setAppLang(AppLang lang, {bool manual = true}) async {
  if (manual) _manual = true;
  await _apply(lang);
  try {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_prefsKey, lang.code);
    if (manual) await sp.setBool(_manualKey, true);
  } catch (_) {}
}

/// The language a zone speaks: Morocco and France → French, Mexico and
/// Spain → Spanish. Arabic and English stay one tap away in the picker.
AppLang? langForCountry(String? country) => switch (country) {
      'MA' || 'FR' => AppLang.fr,
      'MX' || 'ES' => AppLang.es,
      _ => null,
    };

/// Follows the customer's zone (chosen city or GPS), unless they picked a
/// language themselves.
Future<void> followZoneLang(String? country) async {
  if (_manual) return;
  final l = langForCountry(country);
  if (l != null && l != appLang) await setAppLang(l, manual: false);
}

/// Rough country for a GPS position, for the zones Promofy serves.
String? countryAt(double lat, double lng) {
  if (lat > 27.6 && lat < 35.95 && lng > -13.2 && lng < -1.0) return 'MA';
  if (lat > 14.5 && lng > -118.5 && lng < -86.5) {
    // North border: the Río Bravo east of Ciudad Juárez, about 32.6° west of it.
    final north = lng > -106.5 ? 25.9 + (lng + 97.2) * -0.634 : 32.65;
    if (lat < north) return 'MX';
  }
  if (lat > 42.5 && lat < 51.2 && lng > -1.75 && lng < 8.3) return 'FR';
  if (lat > 35.95 && lat < 43.9 && lng > -9.4 && lng < 3.4) return 'ES';
  return null;
}

Future<void> _apply(AppLang lang) async {
  await initializeDateFormatting(lang.code);
  Intl.defaultLocale = lang.code;
  appLangNotifier.value = lang;
}

/// Translates a Spanish UI text into the current language. `{0}`, `{1}`… in
/// the text are replaced by [args].
String tr(String es, [List<Object?> args = const []]) {
  var s = es;
  if (appLang != AppLang.es) {
    final row = kStrings[es];
    if (row != null) {
      final v = row[appLang.index - 1];
      if (v.isNotEmpty) s = v;
    }
  }
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i] ?? ''}');
  }
  return s;
}

/// Locale for DateFormat.
String get dateLocale => appLang.code;

/// Date pattern for the current language: drops Spanish words ("d 'de' MMMM").
String dpat(String esPattern) =>
    appLang == AppLang.es ? esPattern : esPattern.replaceAll("'de' ", '').replaceAll(" 'de'", '');

/// Bottom sheet to choose the language.
Future<void> showLanguagePicker(BuildContext context) async {
  final picked = await showModalBottomSheet<AppLang>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Text(tr('Idioma'),
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            for (final l in AppLang.values)
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: l == appLang ? AppTheme.accentColor.withValues(alpha: 0.08) : null,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppTheme.accentColor.withValues(alpha: 0.1),
                  child: Text(l.code.toUpperCase(),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.accentColor)),
                ),
                title: Text(l.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: l == AppLang.es ? Text(l.hint) : null,
                trailing: l == appLang ? Icon(Icons.check_circle_rounded, color: AppTheme.accentColor) : null,
                onTap: () => Navigator.pop(ctx, l),
              ),
          ],
        ),
      ),
    ),
  );
  if (picked != null && picked != appLang) await setAppLang(picked);
}

/// Small "ES / EN / FR / ع" button for screens before sign-in.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, this.light = false});
  final bool light;

  @override
  Widget build(BuildContext context) {
    final color = light ? Colors.white : const Color(0xFF111215);
    return TextButton.icon(
      onPressed: () => showLanguagePicker(context),
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        minimumSize: const Size(0, 36),
        shape: StadiumBorder(side: BorderSide(color: color.withValues(alpha: 0.25))),
      ),
      icon: Icon(Icons.language_rounded, size: 18, color: color),
      label: Text(appLang == AppLang.ar ? 'ع' : appLang.code.toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
    );
  }
}
