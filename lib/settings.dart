import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Player preferences, kept on the device.
/// Without [prefs] (tests) everything lives in memory only.
class Settings extends ChangeNotifier {
  final SharedPreferences? prefs;
  bool _vibration;
  bool _autoWave;

  Settings([this.prefs])
    : _vibration = prefs?.getBool('settings.vibration') ?? true,
      _autoWave = prefs?.getBool('settings.autoWave') ?? false;

  static Future<Settings> load() async =>
      Settings(await SharedPreferences.getInstance());

  bool get vibration => _vibration;
  set vibration(bool on) {
    _vibration = on;
    prefs?.setBool('settings.vibration', on);
    notifyListeners();
  }

  /// Start the next wave of a zone without waiting for the button.
  bool get autoWave => _autoWave;
  set autoWave(bool on) {
    _autoWave = on;
    prefs?.setBool('settings.autoWave', on);
    notifyListeners();
  }

  void buzzBuild() => _buzz(HapticFeedback.selectionClick);
  void buzzPing() => _buzz(HapticFeedback.lightImpact);
  void buzzHullLost() => _buzz(HapticFeedback.heavyImpact);

  void _buzz(Future<void> Function() feedback) {
    if (_vibration) feedback();
  }
}
