import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'firebase_options.dart';
import 'app/app.dart';
import 'services/push_notification_service.dart';
import 'services/remote_config_service.dart';
import 'services/analytics_service.dart';
import 'services/crashlytics_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  const configuredHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '',
  );

  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // Initialize Firebase.
  if (isAndroid) {
    final app = await Firebase.initializeApp();

    final isDemoProject = app.options.projectId == 'demo-focusnflow';

    if (useEmulators && !isDemoProject) {
      throw StateError('Use the Android demo flavor for Firebase emulators.');
    }

    if (!useEmulators && isDemoProject) {
      throw StateError('The demo flavor requires USE_FIREBASE_EMULATORS=true.');
    }
  } else if (useEmulators) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'demo-api-key',
        appId: '1:123456789:web:focusnflowdemo',
        messagingSenderId: '123456789',
        projectId: 'demo-focusnflow',
        storageBucket: 'demo-focusnflow.appspot.com',
        authDomain: 'demo-focusnflow.firebaseapp.com',
      ),
    );
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  // Configure local Firebase emulators.
  if (useEmulators) {
    final host = configuredHost.isNotEmpty
        ? configuredHost
        : (isAndroid ? '10.0.2.2' : '127.0.0.1');

    // Firebase Authentication.
    await FirebaseAuth.instance.useAuthEmulator(
      host,
      9099,
      automaticHostMapping: false,
    );

    // Cloud Firestore.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
    );

    FirebaseFirestore.instance.useFirestoreEmulator(
      host,
      8080,
      automaticHostMapping: false,
    );

    // Cloud Functions.
    FirebaseFunctions.instance.useFunctionsEmulator(
      host,
      5001,
      automaticHostMapping: false,
    );

    // Cloud Storage.
    await FirebaseStorage.instance.useStorageEmulator(
      host,
      9199,
      automaticHostMapping: false,
    );

    debugPrint('FocusNFlow: Firebase emulator mode enabled.');

    debugPrint('FocusNFlow: Emulator host: $host');
  } else {
    debugPrint('FocusNFlow: Production Firebase mode enabled.');
  }

  // Initialize application services.
  await CrashlyticsService.instance.initialize();
  await PushNotificationService.instance.initialize();
  await RemoteConfigService.instance.initialize();
  await AnalyticsService.instance.initialize();

  // Launch the application.
  runApp(const FocusNFlowApp());
}
