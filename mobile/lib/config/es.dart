import 'package:flutter/material.dart';

/// Spanish labels shared across the app (categories, cities, distances).
class Es {
  Es._();

  static const categories = <String, String>{
    'restaurant': 'Restaurantes',
    'cafe': 'Cafeterías',
    'bar': 'Bares',
    'bakery': 'Panaderías y postres',
    'food_truck': 'Food trucks',
    'other': 'Otros',
  };

  static const categoryIcons = <String, IconData>{
    'restaurant': Icons.restaurant_rounded,
    'cafe': Icons.local_cafe_rounded,
    'bar': Icons.local_bar_rounded,
    'bakery': Icons.bakery_dining_rounded,
    'food_truck': Icons.local_shipping_rounded,
    'other': Icons.storefront_rounded,
  };

  /// Singular label for one business ("Restaurante", "Cafetería"…).
  static String category(String? c) => switch (c) {
        'restaurant' => 'Restaurante',
        'cafe' => 'Cafetería',
        'bar' => 'Bar',
        'bakery' => 'Panadería',
        'food_truck' => 'Food truck',
        null || '' => '',
        _ => 'Negocio',
      };

  static const days = <String, String>{
    'monday': 'Lun',
    'tuesday': 'Mar',
    'wednesday': 'Mié',
    'thursday': 'Jue',
    'friday': 'Vie',
    'saturday': 'Sáb',
    'sunday': 'Dom',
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
  final String country; // MX, ES, FR
  const City(this.name, this.state, this.lat, this.lng, [this.country = 'MX']);

  String get countryName => switch (country) { 'ES' => 'España', 'FR' => 'Francia', _ => 'México' };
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

const allCities = <City>[...mexicanCities, ...europeanCities];

City? cityByName(String? name) {
  for (final c in allCities) {
    if (c.name == name) return c;
  }
  return null;
}
