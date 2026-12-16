import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Initializes Firebase safely so the app can run even before platform
/// configuration files (e.g., google-services.json) are added.
class FirebaseInitializer {
  FirebaseInitializer._();

  static bool _isInitialized = false;

  static bool get isInitialized => _isInitialized;

  static Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _isInitialized = Firebase.apps.isNotEmpty;
    } catch (e) {
      debugPrint('Firebase initialization skipped: $e');
      _isInitialized = false;
    }
  }
}
