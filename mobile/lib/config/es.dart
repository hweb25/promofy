import 'package:flutter/material.dart';
import 'i18n.dart';

/// Labels shared across the app (categories, cities, distances), written in
/// Spanish and shown in the app's language through tr().
class Es {
  Es._();

  // Kinds of business: (key, singular, plural, short, icon). Same keys as the
  // business_category enum in Supabase.
  static const _cats = <(String, String, String, String, IconData)>[
    ('restaurant', 'Restaurante', 'Restaurantes', 'Comida', Icons.restaurant_rounded),
    ('cafe', 'Cafetería', 'Cafeterías', 'Café', Icons.local_cafe_rounded),
    ('bar', 'Bar', 'Bares', 'Bares', Icons.local_bar_rounded),
    ('bakery', 'Panadería', 'Panaderías', 'Pan', Icons.bakery_dining_rounded),
    ('pastry', 'Pastelería', 'Pastelerías y repostería', 'Postres', Icons.cake_rounded),
    ('ice_cream', 'Heladería', 'Heladerías y cremerías', 'Helados', Icons.icecream_rounded),
    ('food_truck', 'Food truck', 'Food trucks', 'Food truck', Icons.local_shipping_rounded),
    ('supermarket', 'Supermercado', 'Supermercados', 'Súper', Icons.local_grocery_store_rounded),
    ('grocery', 'Abarrotes', 'Abarrotes y minisúper', 'Abarrotes', Icons.shopping_basket_rounded),
    ('pharmacy', 'Farmacia', 'Farmacias', 'Farmacia', Icons.local_pharmacy_rounded),
    ('spa', 'Spa', 'Spas', 'Spa', Icons.spa_rounded),
    ('massage', 'Masajes', 'Masajes', 'Masajes', Icons.self_improvement_rounded),
    ('beauty', 'Belleza', 'Belleza y barbería', 'Belleza', Icons.content_cut_rounded),
    ('chiropractor', 'Quiropráctico', 'Quiroprácticos', 'Quiro', Icons.accessibility_new_rounded),
    ('dentist', 'Dentista', 'Dentistas', 'Dentista', Icons.medical_services_rounded),
    ('gym', 'Gimnasio', 'Gimnasios', 'Gym', Icons.fitness_center_rounded),
    ('womens_fashion', 'Moda mujer', 'Moda mujer', 'Moda mujer', Icons.woman_rounded),
    ('mens_fashion', 'Moda hombre', 'Moda hombre', 'Moda hombre', Icons.man_rounded),
    ('perfumery', 'Perfumería', 'Perfumerías', 'Perfumes', Icons.auto_awesome_rounded),
    ('retail', 'Tienda', 'Tiendas', 'Tiendas', Icons.shopping_bag_rounded),
    ('attraction', 'Atracción', 'Atracciones', 'Planes', Icons.attractions_rounded),
    ('hotel', 'Hotel', 'Hoteles', 'Hoteles', Icons.hotel_rounded),
    ('other', 'Negocio', 'Otros', 'Otros', Icons.storefront_rounded),
  ];

  /// Groups for pickers (business form, interests).
  static List<(String, List<String>)> get categoryGroups => [
    (tr('Comida y bebida'), ['restaurant', 'cafe', 'bar', 'bakery', 'pastry', 'ice_cream', 'food_truck']),
    (tr('Súper y tiendas'), ['supermarket', 'grocery', 'pharmacy']),
    (tr('Salud y belleza'), ['spa', 'massage', 'beauty', 'chiropractor', 'dentist', 'gym']),
    (tr('Moda y compras'), ['womens_fashion', 'mens_fashion', 'perfumery', 'retail']),
    (tr('Ocio'), ['attraction', 'hotel', 'other']),
  ];

  /// Plural labels ("Cafeterías"), in display order.
  static Map<String, String> get categories => {for (final c in _cats) c.$1: tr(c.$3)};

  static final categoryIcons = <String, IconData>{for (final c in _cats) c.$1: c.$5};

  /// Short label for chips ("Café", "Súper").
  static String categoryShort(String c) =>
      tr(_cats.firstWhere((x) => x.$1 == c, orElse: () => (c, c, c, c, Icons.storefront_rounded)).$4);

  /// Singular label for one business ("Restaurante", "Cafetería"…).
  static String category(String? c) {
    if (c == null || c.isEmpty) return '';
    for (final x in _cats) {
      if (x.$1 == c) return tr(x.$2);
    }
    return tr('Negocio');
  }

  static Map<String, String> get days => {
        'monday': tr('Lun'),
        'tuesday': tr('Mar'),
        'wednesday': tr('Mié'),
        'thursday': tr('Jue'),
        'friday': tr('Vie'),
        'saturday': tr('Sáb'),
        'sunday': tr('Dom'),
      };

  static String distance(double? meters) {
    if (meters == null) return '';
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
}

class City {
  final String name;
  final String state;
  final double lat;
  final double lng;
  final String country; // MX, ES, FR, MA
  /// How far around it to look for deals when the phone is elsewhere: a whole
  /// city, or a few streets for a neighbourhood (Maârif, CFC…).
  final int radiusMeters;
  const City(this.name, this.state, this.lat, this.lng, [this.country = 'MX', this.radiusMeters = 20000]);

  String get countryName => switch (country) {
        'ES' => tr('España'),
        'FR' => tr('Francia'),
        'MA' => tr('Marruecos'),
        _ => tr('México'),
      };
}

const mexicanCities = <City>[
  City('Ciudad de México', 'Ciudad de México', 19.4326, -99.1332),
  City('Guadalajara', 'Jalisco', 20.6597, -103.3496),
  City('Monterrey', 'Nuevo León', 25.6866, -100.3161),
  City('Puebla', 'Puebla', 19.0414, -98.2063),
  City('Querétaro', 'Querétaro', 20.5888, -100.3899),
  City('Mérida', 'Yucatán', 20.9674, -89.5926),
  City('Cancún', 'Quintana Roo', 21.1619, -86.8515),
  City('Tijuana', 'Baja California', 32.5149, -117.0382),
  City('León', 'Guanajuato', 21.1250, -101.6860),
  City('Toluca', 'Estado de México', 19.2826, -99.6557),
  City('San Luis Potosí', 'San Luis Potosí', 22.1565, -100.9855),
  City('Oaxaca', 'Oaxaca', 17.0732, -96.7266),
];

/// Spain and the south of France (Valencia → Barcelona → Perpignan).
const europeanCities = <City>[
  City('Valencia', 'Comunitat Valenciana', 39.4699, -0.3763, 'ES'),
  City('Castellón de la Plana', 'Comunitat Valenciana', 39.9864, -0.0513, 'ES'),
  City('Tarragona', 'Cataluña', 41.1189, 1.2445, 'ES'),
  City('Barcelona', 'Cataluña', 41.3874, 2.1686, 'ES'),
  City('Girona', 'Cataluña', 41.9794, 2.8214, 'ES'),
  City('Madrid', 'Comunidad de Madrid', 40.4168, -3.7038, 'ES'),
  City('Perpiñán', 'Occitania', 42.6887, 2.8948, 'FR'),
];

/// Morocco: the main cities.
const moroccanCities = <City>[
  City('Casablanca', 'Casablanca-Settat', 33.5731, -7.5898, 'MA'),
  City('Rabat', 'Rabat-Salé-Kénitra', 34.0209, -6.8416, 'MA'),
  City('Marrakech', 'Marrakech-Safi', 31.6295, -7.9811, 'MA'),
  City('Tanger', 'Tanger-Tétouan-Al Hoceïma', 35.7595, -5.8340, 'MA'),
  City('Fès', 'Fès-Meknès', 34.0181, -5.0078, 'MA'),
  City('Meknès', 'Fès-Meknès', 33.8935, -5.5473, 'MA'),
  City('Agadir', 'Souss-Massa', 30.4278, -9.5981, 'MA'),
  City('Tétouan', 'Tanger-Tétouan-Al Hoceïma', 35.5785, -5.3684, 'MA'),
  City('Kénitra', 'Rabat-Salé-Kénitra', 34.2610, -6.5802, 'MA'),
  City('El Jadida', 'Casablanca-Settat', 33.2316, -8.5007, 'MA'),
  City('Oujda', "L'Oriental", 34.6814, -1.9086, 'MA'),
  City('Essaouira', 'Marrakech-Safi', 31.5085, -9.7595, 'MA'),
];

/// Casablanca neighbourhoods: deals a few streets around, not the whole city.
const casablancaZones = <City>[
  City('Casablanca Finance City (CFC)', 'Casablanca', 33.5660, -7.6620, 'MA', 2500),
  City('Maârif', 'Casablanca', 33.5822, -7.6368, 'MA', 2500),
  City('Bourgogne', 'Casablanca', 33.5985, -7.6395, 'MA', 2500),
  City('Avenue Tantan', 'Casablanca', 33.5735, -7.6280, 'MA', 2500),
];

const allCities = <City>[...mexicanCities, ...europeanCities, ...moroccanCities, ...casablancaZones];

City? cityByName(String? name) {
  for (final c in allCities) {
    if (c.name == name) return c;
  }
  return null;
}
