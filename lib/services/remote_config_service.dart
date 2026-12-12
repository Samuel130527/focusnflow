import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

class RemoteConfigService {
  RemoteConfigService._();

  static final RemoteConfigService instance = RemoteConfigService._();

  static const bool _useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  static const Map<String, dynamic> defaults = {
    'room_stale_minutes': 15,
    'default_study_minutes': 25,
    'default_break_minutes': 5,
    'planner_enabled': true,
    'resources_enabled': true,
    'announcement_message': 'Welcome to FocusNFlow!',
  };

  FirebaseRemoteConfig? _config;

  bool _initialized = false;
  bool _remoteFetchSucceeded = false;

  bool get isInitialized => _initialized;

  bool get remoteFetchSucceeded => _remoteFetchSucceeded;

  Future<void> initialize() async {
    if (_initialized) return;

    if (_useEmulators) {
      _initialized = true;
      debugPrint('Remote Config: Using local defaults.');
      return;
    }

    try {
      final config = FirebaseRemoteConfig.instance;

      await config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 5),
          minimumFetchInterval: kDebugMode
              ? const Duration(minutes: 1)
              : const Duration(hours: 1),
        ),
      );

      await config.setDefaults(defaults);

      _config = config;

      await config.fetchAndActivate();

      _remoteFetchSucceeded = true;

      debugPrint('Remote Config: Fetch completed.');
    } catch (e) {
      debugPrint('Remote Config fallback: $e');
    } finally {
      _initialized = true;
    }
  }

  int _getInt(String key) {
    return _config?.getInt(key) ?? defaults[key] as int;
  }

  bool _getBool(String key) {
    return _config?.getBool(key) ?? defaults[key] as bool;
  }

  String _getString(String key) {
    return _config?.getString(key) ?? defaults[key] as String;
  }

  int get roomStaleMinutes =>
      _getInt('room_stale_minutes').clamp(1, 60).toInt();

  int get defaultStudyMinutes =>
      _getInt('default_study_minutes').clamp(1, 120).toInt();

  int get defaultBreakMinutes =>
      _getInt('default_break_minutes').clamp(1, 30).toInt();

  bool get plannerEnabled => _getBool('planner_enabled');

  bool get resourcesEnabled => _getBool('resources_enabled');

  String get announcementMessage {
    final message = _getString('announcement_message').trim();

    return message.isEmpty
        ? defaults['announcement_message'] as String
        : message;
  }
}
