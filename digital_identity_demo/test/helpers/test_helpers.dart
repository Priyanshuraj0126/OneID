import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:digital_identity_demo/services/env_service.dart';
import 'package:digital_identity_demo/services/firebase_service.dart';

/// A class with helper methods for testing
class TestHelpers {
  /// Set up asset bundle for testing
  static Future<void> setUpAssetBundle() async {
    // For now, we'll use a simpler approach that doesn't require mocking
    debugPrint('Asset bundle setup for testing would go here');
  }

  /// Create a mock EnvService for testing
  static EnvService getMockEnvService() {
    return EnvService(); // Return actual service for now
  }

  /// Create a mock FirebaseService for testing
  static FirebaseService getMockFirebaseService() {
    return FirebaseService(); // Return actual service for now
  }
}

/// A mock asset bundle for testing - simplified version
class TestDefaultAssetBundle extends CachingAssetBundle {
  /// Register this asset bundle - simplified for now
  static void register() {
    debugPrint('Asset bundle registration would go here');
    // Would normally use ServicesBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler
    // but we'll skip this for now since it's causing errors
  }

  @override
  Future<ByteData> load(String key) async {
    if (key == 'assets/images/app_logo.png') {
      // Return a simple 1x1 transparent pixel as the placeholder logo
      return Uint8List.fromList([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x48,
        0x44,
        0x52,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x01,
        0x08,
        0x06,
        0x00,
        0x00,
        0x00,
        0x1F,
        0x15,
        0xC4,
        0x89,
        0x00,
        0x00,
        0x00,
        0x0B,
        0x49,
        0x44,
        0x41,
        0x54,
        0x08,
        0xD7,
        0x63,
        0x60,
        0x00,
        0x02,
        0x00,
        0x00,
        0x05,
        0x00,
        0x01,
        0xE2,
        0x26,
        0x05,
        0x9A,
        0x00,
        0x00,
        0x00,
        0x00,
        0x49,
        0x45,
        0x4E,
        0x44,
        0xAE,
        0x42,
        0x60,
        0x82
      ]).buffer.asByteData();
    }

    throw Exception('Asset not found: $key');
  }
}
