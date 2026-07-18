import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Giphy API key for stickers & GIFs in chat (loaded from `.env`).
abstract final class GiphyConstants {
  static String get apiKey {
    final value = dotenv.env['GIPHY_API_KEY']?.trim() ?? '';
    if (value.isEmpty) {
      throw StateError(
        'Missing "GIPHY_API_KEY" in .env. Copy .env.example to .env and fill in your keys.',
      );
    }
    return value;
  }
}
