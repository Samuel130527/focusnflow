import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'firebase_options.dart';
import 'app/app.dart';
import 'services/push_notification_service.dart';

import 'package:firebase_storage/firebase_storage.dart';

import 'services/remote_config_service.dart';
import 'services/analytics_service.dart';
import 'services/crashlytics_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  if (useEmulators) {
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

    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';

    await FirebaseAuth.instance.useAuthEmulator(host, 9099);

    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
    );

    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);

    FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);
    await FirebaseStorage.instance.useStorageEmulator(host, 9199);

    debugPrint('FocusNFlow: Firebase emulator mode enabled.');
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    debugPrint('FocusNFlow: Production Firebase mode enabled.');
  }

  await CrashlyticsService.instance.initialize();
  await PushNotificationService.instance.initialize();
  await RemoteConfigService.instance.initialize();
  await AnalyticsService.instance.initialize();

  runApp(const FocusNFlowApp());
}
