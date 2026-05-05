import 'package:shared_preferences/shared_preferences.dart';

import 'tail_light_ble_service.dart';

/// Persists and restores user-selected app state (animation, color, running mode).
/// The firmware has no read characteristic, so the app must track state locally.
class TailLightStatePersistence {
  TailLightStatePersistence._();

  static final TailLightStatePersistence instance =
      TailLightStatePersistence._();

  static const _prefAnimationId = 'tail_light_animation_id';
  static const _prefColorR = 'tail_light_color_r';
  static const _prefColorG = 'tail_light_color_g';
  static const _prefColorB = 'tail_light_color_b';
  static const _prefColorW = 'tail_light_color_w';
  static const _prefRunningMode = 'tail_light_running_mode';
  static const _prefBleModeEnabled = 'tail_light_ble_mode_enabled';
  static const _prefCachedDeviceAddress = 'tail_light_cached_device_address';
  static const _prefCachedDeviceName = 'tail_light_cached_device_name';

  late SharedPreferences _prefs;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _initialized = true;
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('TailLightStatePersistence not initialized');
    }
  }

  // ── Animation ─────────────────────────────────────────────────────────────

  Future<void> setSelectedAnimationId(int? id) async {
    _ensureInitialized();
    if (id == null) {
      await _prefs.remove(_prefAnimationId);
    } else {
      await _prefs.setInt(_prefAnimationId, id);
    }
  }

  int? getSelectedAnimationId() {
    _ensureInitialized();
    return _prefs.getInt(_prefAnimationId);
  }

  // ── Color (RGBW) ──────────────────────────────────────────────────────────

  Future<void> setSelectedColor({
    required int red,
    required int green,
    required int blue,
    required int white,
  }) async {
    _ensureInitialized();
    await Future.wait<bool>([
      _prefs.setInt(_prefColorR, red),
      _prefs.setInt(_prefColorG, green),
      _prefs.setInt(_prefColorB, blue),
      _prefs.setInt(_prefColorW, white),
    ]);
  }

  ({int red, int green, int blue, int white})? getSelectedColor() {
    _ensureInitialized();
    final r = _prefs.getInt(_prefColorR);
    final g = _prefs.getInt(_prefColorG);
    final b = _prefs.getInt(_prefColorB);
    final w = _prefs.getInt(_prefColorW);

    if (r == null || g == null || b == null || w == null) {
      return null;
    }

    return (red: r, green: g, blue: b, white: w);
  }

  // ── Running Mode (Per Device) ────────────────────────────────────────────

  String _getRunningModeKey(String deviceAddress) {
    return '${_prefRunningMode}_$deviceAddress';
  }

  Future<void> setSelectedRunningMode(
    TailLightRunningMode mode,
    String deviceAddress,
  ) async {
    _ensureInitialized();
    await _prefs.setString(_getRunningModeKey(deviceAddress), mode.toString());
  }

  TailLightRunningMode? getSelectedRunningMode(String deviceAddress) {
    _ensureInitialized();
    final modeStr = _prefs.getString(_getRunningModeKey(deviceAddress));
    if (modeStr == null) {
      return null;
    }

    try {
      return TailLightRunningMode.values.firstWhere(
        (e) => e.toString() == modeStr,
      );
    } catch (e) {
      return null;
    }
  }

  // ── BLE Mode Status ───────────────────────────────────────────────────────

  Future<void> setBleModeEnabled(bool enabled) async {
    _ensureInitialized();
    await _prefs.setBool(_prefBleModeEnabled, enabled);
  }

  bool getBleModeEnabled() {
    _ensureInitialized();
    return _prefs.getBool(_prefBleModeEnabled) ?? false;
  }

  // ── Cached Device ─────────────────────────────────────────────────────────

  Future<void> setCachedDevice({
    required String address,
    required String name,
  }) async {
    _ensureInitialized();
    await Future.wait<bool>([
      _prefs.setString(_prefCachedDeviceAddress, address),
      _prefs.setString(_prefCachedDeviceName, name),
    ]);
  }

  ({String address, String name})? getCachedDevice() {
    _ensureInitialized();
    final address = _prefs.getString(_prefCachedDeviceAddress);
    final name = _prefs.getString(_prefCachedDeviceName);

    if (address == null || name == null) {
      return null;
    }

    return (address: address, name: name);
  }

  Future<void> clearCachedDevice() async {
    _ensureInitialized();
    await Future.wait<bool>([
      _prefs.remove(_prefCachedDeviceAddress),
      _prefs.remove(_prefCachedDeviceName),
    ]);
  }

  Future<void> clearAll() async {
    _ensureInitialized();
    await Future.wait<bool>([
      _prefs.remove(_prefAnimationId),
      _prefs.remove(_prefColorR),
      _prefs.remove(_prefColorG),
      _prefs.remove(_prefColorB),
      _prefs.remove(_prefColorW),
      _prefs.remove(_prefRunningMode),
      _prefs.remove(_prefBleModeEnabled),
      _prefs.remove(_prefCachedDeviceAddress),
      _prefs.remove(_prefCachedDeviceName),
    ]);
  }
}
