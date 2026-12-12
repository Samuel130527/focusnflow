import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class CrashlyticsService {
  CrashlyticsService._();

  static final CrashlyticsService instance = CrashlyticsService._();

  static const bool _useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  static const bool _enableTestCrash = bool.fromEnvironment(
    'ENABLE_TEST_CRASH',
    defaultValue: false,
  );

  FirebaseCrashlytics? _crashlytics;

  bool get isSupported =>
      !_useEmulators &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get canTestCrash =>
      _enableTestCrash && isSupported && _crashlytics != null;

  Future<void> initialize() async {
    if (!isSupported) {
      debugPrint('Crashlytics: Disabled in this environment.');
      return;
    }

    try {
      final crashlytics = FirebaseCrashlytics.instance;

      await crashlytics.setCrashlyticsCollectionEnabled(true);

      _crashlytics = crashlytics;

      FlutterError.onError = (details) {
        FlutterError.presentError(details);

        unawaited(crashlytics.recordFlutterFatalError(details));
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        unawaited(recordError(error, stack, fatal: true));

        return true;
      };

      debugPrint('Crashlytics: Initialized successfully.');
    } catch (error) {
      _crashlytics = null;

      debugPrint('Crashlytics initialization failed: $error');
    }
  }

  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) async {
    try {
      await _crashlytics?.recordError(error, stack, fatal: fatal);
    } catch (reportingError) {
      debugPrint('Crashlytics reporting failed: $reportingError');
    }
  }

  Future<void> recordTestError() async {
    if (!canTestCrash) return;

    await recordError(
      StateError('FocusNFlow controlled non-fatal test'),
      StackTrace.current,
    );
  }

  void triggerTestCrash() {
    if (!canTestCrash) return;

    _crashlytics?.crash();
  }
}
