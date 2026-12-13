import 'package:shared_preferences/shared_preferences.dart';

final class PairedScale {
  final String deviceId;
  final String name;

  const PairedScale({required this.deviceId, required this.name});
}

abstract interface class ScalePairingStore {
  Future<PairedScale?> load();
  Future<void> save(PairedScale scale);
  Future<void> clear();
}

/// Per device and never synced: a Bluetooth id means nothing on another phone.
class SharedPreferencesScalePairingStore implements ScalePairingStore {
  static const _idKey = 'scale_device_id';
  static const _nameKey = 'scale_device_name';

  @override
  Future<PairedScale?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_idKey);
    if (id == null) {
      return null;
    }
    return PairedScale(deviceId: id, name: prefs.getString(_nameKey) ?? id);
  }

  @override
  Future<void> save(PairedScale scale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_idKey, scale.deviceId);
    await prefs.setString(_nameKey, scale.name);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_idKey);
    await prefs.remove(_nameKey);
  }
}
