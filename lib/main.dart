import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'core/config/emulator_config.dart';
import 'core/theme/app_theme.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth_wrapper.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: useFirebaseEmulators
        ? const FirebaseOptions(
            apiKey: 'demo-api-key',
            appId: '1:1234567890:web:0000000000000000',
            messagingSenderId: '1234567890',
            projectId: emulatorProjectId,
            authDomain: 'demo-ironclad.firebaseapp.com',
          )
        : DefaultFirebaseOptions.currentPlatform,
  );
  if (useFirebaseEmulators) {
    await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  }

  // Define a persistência local para o navegador.
  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.darkTheme,
      home: SplashScreen(
        onFinished: () {
          navigatorKey.currentState!.pushReplacement(
            MaterialPageRoute(builder: (context) => const AuthWrapper()),
          );
        },
      ),
    );
  }
}
