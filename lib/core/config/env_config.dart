import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Typed accessors for secrets loaded from the root `.env` file.
abstract final class EnvConfig {
  static String _require(String key) {
    final value = dotenv.env[key]?.trim() ?? '';
    if (value.isEmpty) {
      throw StateError(
        'Missing "$key" in .env. Copy .env.example to .env and fill in your keys.',
      );
    }
    return value;
  }

  static String get geminiApiKey => _require('GEMINI_API_KEY');

  static String get giphyApiKey => _require('GIPHY_API_KEY');

  static String get cloudinaryCloudName => _require('CLOUDINARY_CLOUD_NAME');

  static String get cloudinaryUploadPreset =>
      _require('CLOUDINARY_UPLOAD_PRESET');

  static String get firebaseApiKey => _require('FIREBASE_API_KEY');

  static String get firebaseAppIdAndroid => _require('FIREBASE_APP_ID_ANDROID');

  static String get firebaseAppIdIos => _require('FIREBASE_APP_ID_IOS');

  static String get firebaseMessagingSenderId =>
      _require('FIREBASE_MESSAGING_SENDER_ID');

  static String get firebaseProjectId => _require('FIREBASE_PROJECT_ID');

  static String get firebaseStorageBucket => _require('FIREBASE_STORAGE_BUCKET');

  static String get firebaseIosBundleId => _require('FIREBASE_IOS_BUNDLE_ID');
}
