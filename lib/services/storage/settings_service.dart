import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thirty_more_meters/services/storage/save_service.dart';

class SettingsService extends ValueNotifier<bool> {
  static const String _snapToRoadsKey = 'snap_to_roads';
  static const String _dailyGoalKey = 'daily_goal_minutes';
  static const String _languageKey = 'app_language';

  final dailyGoalMinutes = ValueNotifier<int>(120);
  final languageCode = ValueNotifier<String>('en');

  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;

  SettingsService._internal() : super(true) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    value = await _getBool(_snapToRoadsKey, prefs.getBool(_snapToRoadsKey));
    dailyGoalMinutes.value = await _getInt(
      _dailyGoalKey,
      prefs.getInt(_dailyGoalKey),
    );
    languageCode.value = await _getString(
      _languageKey,
      prefs.getString(_languageKey),
    );
  }

  /// Reads a value from the DB; falls back to a legacy SharedPreferences
  /// value and copies it into the DB once.
  Future<bool> _getBool(String key, bool? legacy) async {
    final stored = await SaveService.getSetting(key);
    if (stored != null) return stored == 'true';
    final result = legacy ?? true;
    if (legacy != null) await SaveService.setSetting(key, '$legacy');
    return result;
  }

  Future<int> _getInt(String key, int? legacy) async {
    final stored = await SaveService.getSetting(key);
    if (stored != null) return int.tryParse(stored) ?? 120;
    final result = legacy ?? 120;
    if (legacy != null) await SaveService.setSetting(key, '$legacy');
    return result;
  }

  Future<String> _getString(String key, String? legacy) async {
    final stored = await SaveService.getSetting(key);
    if (stored != null) return stored;
    final result = legacy ?? 'en';
    if (legacy != null) await SaveService.setSetting(key, legacy);
    return result;
  }

  Future<void> setSnapToRoads(bool enabled) async {
    if (value == enabled) return;
    value = enabled;
    await SaveService.setSetting(_snapToRoadsKey, '$enabled');
  }

  Future<void> setDailyGoalMinutes(int minutes) async {
    dailyGoalMinutes.value = minutes;
    await SaveService.setSetting(_dailyGoalKey, '$minutes');
  }

  Future<void> setLanguage(String code) async {
    if (languageCode.value == code) return;
    languageCode.value = code;
    await SaveService.setSetting(_languageKey, code);
  }
}
