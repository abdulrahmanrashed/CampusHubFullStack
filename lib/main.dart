import 'package:campushub/LogInTo/wrapper.dart';
import 'package:campushub/core/theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';

String _env(String key) {
  final value = dotenv.env[key]?.trim() ?? '';
  if (value.isEmpty) {
    throw StateError(
      'Missing "$key" in .env. Copy .env.example to .env and fill in your keys.',
    );
  }
  return value;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  try {
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: _env('FIREBASE_API_KEY'),
        appId: isIos ? _env('FIREBASE_APP_ID_IOS') : _env('FIREBASE_APP_ID_ANDROID'),
        messagingSenderId: _env('FIREBASE_MESSAGING_SENDER_ID'),
        projectId: _env('FIREBASE_PROJECT_ID'),
        storageBucket: _env('FIREBASE_STORAGE_BUCKET'),
        iosBundleId: isIos ? _env('FIREBASE_IOS_BUNDLE_ID') : null,
      ),
    );
    debugPrint('Firebase initialized successfully from .env');
  } catch (e) {
    debugPrint('Error initializing Firebase: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'CampusHub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: wrapper(),
    );
  }
}
