import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  static const bool _useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  static const String announcementsTopic = 'focusnflow_announcements';

  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<String>? _unregistrationSubscription;

  final _foregroundMessages = StreamController<RemoteMessage>.broadcast();

  final _openedMessages = StreamController<RemoteMessage>.broadcast();

  final _registrationEvents = StreamController<String>.broadcast();

  RemoteMessage? _pendingMessage;
  String? _installationId;

  bool _initialized = false;

  bool get isSupported =>
      !_useEmulators &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  String? get installationId => _installationId;

  Stream<String> get registrationEvents => _registrationEvents.stream;

  Stream<RemoteMessage> get foregroundMessages => _foregroundMessages.stream;

  Stream<RemoteMessage> get openedMessages => _openedMessages.stream;

  RemoteMessage? takePendingMessage() {
    final message = _pendingMessage;
    _pendingMessage = null;
    return message;
  }

  Future<void> initialize() async {
    if (!isSupported || _initialized) return;

    _initialized = true;

    _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
      _foregroundMessages.add(message);
    });

    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
      message,
    ) {
      _pendingMessage = message;
      _openedMessages.add(message);
    });

    _registrationSubscription = FirebaseMessaging.instance.onRegistered.listen((
      id,
    ) {
      _installationId = id;
      _registrationEvents.add(id);

      debugPrint('FocusNFlow: FCM registration completed.');
    });

    _unregistrationSubscription = FirebaseMessaging.instance.onUnregistered
        .listen((id) {
          if (_installationId == id) {
            _installationId = null;
          }

          debugPrint('FocusNFlow: FCM unregistration completed.');
        });

    try {
      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage();

      _pendingMessage ??= initialMessage;

      debugPrint('FocusNFlow: FCM initialized.');
    } catch (_) {
      debugPrint('FocusNFlow: Unable to read initial message.');
    }
  }

  Future<bool> requestPermission() async {
    if (!isSupported) return false;

    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<bool> registerDevice() async {
    if (!isSupported) return false;

    final granted = await requestPermission();

    if (!granted) return false;

    await FirebaseMessaging.instance.register();

    return true;
  }

  Future<bool> enableAnnouncements() async {
    if (!isSupported) return false;

    final registered = await registerDevice();

    if (!registered) return false;

    await FirebaseMessaging.instance.subscribeToTopic(announcementsTopic);

    return true;
  }

  Future<void> disableAnnouncements() async {
    if (!isSupported) return;

    await FirebaseMessaging.instance.unsubscribeFromTopic(announcementsTopic);
  }

  Future<void> clearDeviceRegistration() async {
    if (!isSupported) return;

    try {
      await disableAnnouncements();
    } finally {
      await FirebaseMessaging.instance.unregister();

      _installationId = null;
      _pendingMessage = null;
    }
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _registrationSubscription?.cancel();
    await _unregistrationSubscription?.cancel();

    _initialized = false;
  }
}
