import 'package:shared_preferences/shared_preferences.dart';

class LocalSessionDataSource {
  const LocalSessionDataSource(this._preferences);

  static const _useLocallyKey = 'use_locally';

  final SharedPreferences _preferences;

  bool get isUsingLocally => _preferences.getBool(_useLocallyKey) ?? false;

  Future<void> setUseLocally(bool enabled) async {
    await _preferences.setBool(_useLocallyKey, enabled);
  }

  Future<void> clear() => _preferences.remove(_useLocallyKey);
}
