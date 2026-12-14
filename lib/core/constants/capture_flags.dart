import 'package:flutter/foundation.dart';

/// Screenshot-only switches. Nothing here is a product setting: every flag is
/// off unless a capture build sets it explicitly, so a normal build behaves
/// exactly as before.
///
/// A headless browser never settles the entry animations in time, which makes a
/// captured screen look blank or empty. `CAPTURE_STATIC_ENTRY` (or `?static=1`
/// on the web) skips them, so the capture shows the screen as it looks 600ms in
/// on a phone.
class CaptureFlags {
  static bool staticEntryAnimations = const bool.fromEnvironment('CAPTURE_STATIC_ENTRY');

  /// Call from main() with Uri.base, before the router rewrites the URL.
  static void readFromUri(Uri uri) {
    // A phone install has no URL to read: a launcher start hands the app no
    // query string. Guarding here means a future deep link cannot switch a
    // capture flag on in a shipped build.
    if (!kIsWeb) return;
    if (uri.queryParameters['static'] == '1') staticEntryAnimations = true;
  }

  /// Duration for an entry animation: zero in a capture build.
  static Duration get entry => staticEntryAnimations ? Duration.zero : const Duration(milliseconds: 600);

  static Duration get entryDelay => staticEntryAnimations ? Duration.zero : const Duration(milliseconds: 300);
}
