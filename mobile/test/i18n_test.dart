import 'package:flutter_test/flutter_test.dart';
import 'package:promofy/config/es.dart';
import 'package:promofy/config/i18n.dart';
import 'package:promofy/models/ordering.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('tr translates and fills placeholders', () async {
    await setAppLang(AppLang.fr);
    expect(tr('Ciudad'), 'Ville');
    expect(tr('Vence en {0} días', [3]), 'Expire dans 3 jours');
    await setAppLang(AppLang.ar);
    expect(tr('Idioma'), 'اللغة');
    expect(appLang.rtl, isTrue);
    await setAppLang(AppLang.es);
    expect(tr('Vence en {0} días', [3]), 'Vence en 3 días');
    expect(Es.category('cafe'), 'Cafetería');
  });

  test('zones pick the country', () {
    expect(countryAt(33.5822, -7.6368), 'MA'); // Maârif
    expect(countryAt(19.4326, -99.1332), 'MX'); // CDMX
    expect(countryAt(29.76, -95.37), isNull); // Houston
    expect(countryAt(39.4699, -0.3763), 'ES'); // Valencia
    expect(countryAt(42.6887, 2.8948), 'FR'); // Perpignan
    expect(langForCountry('MA'), AppLang.fr);
    expect(cityByName('Maârif')?.country, 'MA');
  });

  test('money per country', () {
    expect(formatMoney(45, currencyFor('MA')), '45 DH');
    expect(formatMoney(3.8, currencyFor('ES')), '3,80 €');
    expect(formatMoney(120, currencyFor('MX')), '\$120');
  });

  test('a manual choice beats the zone', () async {
    await setAppLang(AppLang.en);
    await followZoneLang('MA');
    expect(appLang, AppLang.en);
  });
}
