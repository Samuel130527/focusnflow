import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app_theme.dart';
import '../screens/auth/login_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../services/push_notification_service.dart';

class FocusNFlowApp extends StatefulWidget {
  const FocusNFlowApp({super.key});

  @override
  State<FocusNFlowApp> createState() => _FocusNFlowAppState();
}

class _FocusNFlowAppState extends State<FocusNFlowApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  final _pushService = PushNotificationService.instance;

  late final Stream<User?> _authStream;

  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

  @override
  void initState() {
    super.initState();

    _authStream = FirebaseAuth.instance.authStateChanges();

    _foregroundSubscription = _pushService.foregroundMessages.listen(
      _showNotification,
    );

    _openedSubscription = _pushService.openedMessages.listen((_) {
      _handlePendingNotification();
    });
  }

  void _showNotification(RemoteMessage message) {
    if (!mounted || FirebaseAuth.instance.currentUser == null) {
      return;
    }

    final title = message.notification?.title ?? 'FocusNFlow';

    final body = message.notification?.body ?? 'You have a new update.';

    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('$title\n$body'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(label: 'View', onPressed: _openNotifications),
      ),
    );
  }

  void _openNotifications() {
    if (!mounted || FirebaseAuth.instance.currentUser == null) {
      return;
    }

    _navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  void _handlePendingNotification() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          FirebaseAuth.instance.currentUser == null ||
          _navigatorKey.currentState == null) {
        return;
      }

      final message = _pushService.takePendingMessage();

      if (message != null) {
        _openNotifications();
      }
    });
  }

  @override
  void dispose() {
    _foregroundSubscription?.cancel();
    _openedSubscription?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      title: 'FocusNFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: StreamBuilder<User?>(
        stream: _authStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return const Scaffold(
              body: Center(child: Text('Unable to check login status.')),
            );
          }

          if (snapshot.hasData) {
            _handlePendingNotification();

            return DashboardScreen(key: ValueKey(snapshot.data!.uid));
          }

          return const LoginScreen();
        },
      ),
    );
  }
}
