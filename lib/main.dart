import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:thirty_more_meters/pages/auth_page.dart';
import 'package:thirty_more_meters/pages/journey_tracking_page.dart';
import 'package:thirty_more_meters/services/auth_service.dart';
import 'package:thirty_more_meters/services/log_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LogService.init();

  try {
    if (kIsWeb) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: "AIzaSyClri1sMIuiBIw_Z5PgAEizkdXxkH0py-A",
          authDomain: "thirtymoremeters.firebaseapp.com",
          projectId: "thirtymoremeters",
          storageBucket: "thirtymoremeters.firebasestorage.app",
          messagingSenderId: "851275102882",
          appId: "1:851275102882:web:778d06aca3947b044235fb",
        ),
      );
    } else {
      await Firebase.initializeApp();
    }
  } catch (e) {
    LogService.log('Firebase initialization error: $e');
  }

  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thirty More Meters',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: Colors.green.withOpacity(0.5),
          contentTextStyle: const TextStyle(color: Colors.white),
        ),
      ),
      home: StreamBuilder<User?>(
        stream: AuthService().authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasData && snapshot.data != null) {
            return const JourneyTrackingPage();
          }

          return const AuthPage();
        },
      ),
    );
  }
}
