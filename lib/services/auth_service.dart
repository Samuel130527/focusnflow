import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'push_notification_service.dart';
import 'analytics_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const bool _useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  static Future<void>? _googleInitialization;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  bool get supportsGoogleSignIn =>
      !_useEmulators &&
      (kIsWeb || defaultTargetPlatform == TargetPlatform.android);

  // Register a new user.
  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Email and password authentication.
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    unawaited(AnalyticsService.instance.logLogin(method: 'email'));

    return credential;
  }

  // Google authentication.
  Future<UserCredential> loginWithGoogle() async {
    if (!supportsGoogleSignIn) {
      throw UnsupportedError(
        'Google Sign-In is unavailable in this environment.',
      );
    }

    final UserCredential credential;

    if (kIsWeb) {
      credential = await _auth.signInWithPopup(GoogleAuthProvider());
    } else {
      final googleSignIn = GoogleSignIn.instance;

      try {
        await (_googleInitialization ??= googleSignIn.initialize());
      } catch (_) {
        _googleInitialization = null;
        rethrow;
      }

      final googleUser = await googleSignIn.authenticate();

      final googleAuth = googleUser.authentication;

      final idToken = googleAuth.idToken;

      if (idToken == null) {
        throw StateError('Google authentication did not return an ID token.');
      }

      final googleCredential = GoogleAuthProvider.credential(idToken: idToken);

      credential = await _auth.signInWithCredential(googleCredential);
    }

    unawaited(AnalyticsService.instance.logLogin(method: 'google'));

    return credential;
  }

  // Reset password.
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Sign out.
  Future<void> logout() async {
    try {
      await PushNotificationService.instance.clearDeviceRegistration().timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {
      debugPrint('FocusNFlow: Push registration cleanup incomplete.');
    }

    try {
      if (!kIsWeb && _googleInitialization != null) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {
      debugPrint('Google Sign-In cleanup incomplete.');
    } finally {
      await _auth.signOut();
    }
  }
}
