import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

class AnalyticsService {
  AnalyticsService._();

  static final AnalyticsService instance = AnalyticsService._();

  static const bool _useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  FirebaseAnalytics? _analytics;

  bool get isSupported =>
      !_useEmulators &&
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize() async {
    if (!isSupported) {
      debugPrint('Analytics: Disabled in this environment.');
      return;
    }

    try {
      _analytics = FirebaseAnalytics.instance;

      await _analytics!.setAnalyticsCollectionEnabled(true);

      debugPrint('Analytics: Initialized successfully.');
    } catch (e) {
      _analytics = null;
      debugPrint('Analytics initialization failed: $e');
    }
  }

  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    if (_analytics == null) {
      debugPrint('Analytics local event: $name');
      return;
    }

    try {
      await _analytics!.logEvent(name: name, parameters: parameters);

      debugPrint('Analytics event: $name');
    } catch (e) {
      debugPrint('Analytics event failed: $e');
    }
  }

  Future<void> logLogin({String method = 'email'}) async {
    await logEvent('login', parameters: {'method': method});
  }

  Future<void> logRoomView() async {
    await logEvent('study_room_view');
  }

  Future<void> logGroupJoin() async {
    await logEvent('study_group_join');
  }

  Future<void> logSessionCreated() async {
    await logEvent('study_session_created');
  }

  Future<void> logTimerStarted() async {
    await logEvent('focus_timer_started');
  }

  Future<void> logPlanGenerated({
    required int taskCount,
    required int scheduledCount,
  }) async {
    await logEvent(
      'study_plan_generated',
      parameters: {'task_count': taskCount, 'scheduled_count': scheduledCount},
    );
  }

  Future<void> logResourceUploaded() async {
    await logEvent('study_resource_uploaded');
  }
}
