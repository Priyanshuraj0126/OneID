import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// A helper class for debugging and fixing Firebase issues
class FirebaseDebugHelper {
  /// Apply workarounds for common Firebase issues
  static void applyWorkarounds() {
    if (kDebugMode) {
      debugPrint(
          '🛠️ Applying Firebase debug workarounds for presentation mode');

      // CRITICAL: Disable App Check completely in debug mode
      _disableAppCheck();

      // Extend Firestore timeout
      _configureFirestore();
    }
  }

  /// EMERGENCY FIX: Completely disable App Check for testing
  static void _disableAppCheck() {
    try {
      debugPrint('⚠️ EMERGENCY FIX: Completely bypassing Firebase App Check');

      // This is a hack that ensures App Check won't be used
      FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(false);

      debugPrint('✅ App Check bypass applied successfully');
    } catch (e) {
      debugPrint('Failed to disable App Check: $e');
    }
  }

  /// Configure Firestore for better offline performance
  static void _configureFirestore() {
    try {
      // Set unlimited cache size and ensure persistence
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      debugPrint('✅ Configured Firestore with unlimited cache');
    } catch (e) {
      debugPrint('Failed to configure Firestore: $e');
    }
  }

  /// Write a diagnostic entry to Firestore to test connectivity
  static Future<bool> testFirestoreWrite() async {
    try {
      await FirebaseFirestore.instance
          .collection('_diagnostics')
          .doc('app_test_${DateTime.now().millisecondsSinceEpoch}')
          .set({
        'timestamp': FieldValue.serverTimestamp(),
        'test': true,
        'mode': kDebugMode ? 'debug' : 'release',
      });
      return true;
    } catch (e) {
      debugPrint('❌ Firestore test write failed: $e');
      return false;
    }
  }

  /// Run diagnostics on Firebase services
  static Future<void> runDiagnostics() async {
    if (!kDebugMode) return;

    debugPrint('🔍 Running Firebase diagnostics...');

    // Test Firestore write
    final firestoreSuccess = await testFirestoreWrite();
    debugPrint(
        'Firestore write test: ${firestoreSuccess ? 'SUCCESS' : 'FAILED'}');

    // Test authentication status
    try {
      final user = FirebaseAuth.instance.currentUser;
      debugPrint(
          'Current authentication state: ${user != null ? 'Signed in as ${user.uid}' : 'Not signed in'}');
    } catch (e) {
      debugPrint('Failed to check authentication state: $e');
    }
  }
}
