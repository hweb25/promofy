import 'package:shared_preferences/shared_preferences.dart';

/// Which side of the app was used last on this phone: the customer app or
/// the business panel. The app opens there next time (customer by default).
class AppMode {
  static const _key = 'last_mode';
  static SharedPreferences? _sp;

  static Future<void> init() async {
    _sp = await SharedPreferences.getInstance();
  }

  /// 'consumer', 'business' or null if never recorded.
  static String? get last => _sp?.getString(_key);

  static void remember(String mode) {
    if (_sp != null && last != mode) _sp!.setString(_key, mode);
  }
}
