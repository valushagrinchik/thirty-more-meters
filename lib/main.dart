import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:thirty_more_meters/pages/auth_page.dart';
import 'package:thirty_more_meters/pages/main_page.dart';
import 'package:thirty_more_meters/services/auth/auth_service.dart';
import 'package:thirty_more_meters/services/core/log_service.dart';
import 'package:thirty_more_meters/services/map/map_tile_provider.dart';
import 'package:thirty_more_meters/services/storage/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LogService.init();
  await initMapTileCache();

  FlutterError.onError = (details) {
    LogService.log(
      'FlutterError: ${details.exceptionAsString()}\n${details.stack}',
    );
    FlutterError.presentError(details);
  };

  ui.PlatformDispatcher.instance.onError = (error, stack) {
    LogService.log('PlatformDispatcher error: $error\n$stack');
    return true;
  };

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
    debugPrint('Firebase initialization error: $e');
  }

  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.light(
      primary: const Color(0xFF3F523D),
      secondary: const Color(0xFFA8B89F),
      tertiary: const Color(0xFFE9E7D9),
      error: const Color(0xFFD32F2F),
      surface: const Color(0xFFF7F5EC),
    );

    return ValueListenableBuilder<String>(
      valueListenable: SettingsService().languageCode,
      builder: (context, lang, _) {
        return MaterialApp(
          title: 'Thirty More Meters',
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('ru')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: colorScheme,
            fontFamily: 'Inter',
            snackBarTheme: SnackBarThemeData(
              backgroundColor: colorScheme.primary.withValues(alpha: 0.5),
              contentTextStyle: TextStyle(color: colorScheme.onPrimary),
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
                return const MainPage();
              }

              return const AuthPage();
            },
          ),
        );
      },
    );
  }
}
