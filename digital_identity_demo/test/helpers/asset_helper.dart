import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

/// Helper class for managing assets in tests
class AssetHelper {
  /// Create a temporary app logo file for testing
  static Future<void> createTemporaryAppLogo() async {
    try {
      // Simple 1x1 transparent PNG pixel
      final pngBytes = Uint8List.fromList([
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
      ]);

      // Ensure assets/images directory exists
      final assetsDir = Directory('assets/images');
      if (!await assetsDir.exists()) {
        await assetsDir.create(recursive: true);
      }

      // Create the app logo file
      final logoFile = File(path.join('assets/images', 'app_logo.png'));
      await logoFile.writeAsBytes(pngBytes);

      debugPrint('Created temporary app logo at: ${logoFile.path}');
    } catch (e) {
      debugPrint('Failed to create temporary app logo: $e');
    }
  }

  /// Clean up temporary assets after testing
  static Future<void> cleanupTemporaryAssets() async {
    try {
      final logoFile = File(path.join('assets/images', 'app_logo.png'));
      if (await logoFile.exists()) {
        await logoFile.delete();
        debugPrint('Removed temporary app logo');
      }
    } catch (e) {
      debugPrint('Failed to clean up temporary assets: $e');
    }
  }
}
