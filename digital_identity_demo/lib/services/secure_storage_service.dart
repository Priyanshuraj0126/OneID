import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Service for storing sensitive information securely on the device
class SecureStorageService {
  /// The secure storage instance
  final FlutterSecureStorage _storage;

  /// Whether the service is ready for use
  bool _isInitialized = false;

  /// Whether the service is ready for use
  bool get isInitialized => _isInitialized;

  /// Constructor
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Initialize the secure storage service
  Future<void> initialize() async {
    try {
      // Check if storage is accessible by writing and reading a test value
      await _storage.write(key: 'test_key', value: 'test_value');
      final testValue = await _storage.read(key: 'test_key');

      if (testValue != 'test_value') {
        throw Exception('Secure storage validation failed');
      }

      // Clean up test value
      await _storage.delete(key: 'test_key');

      _isInitialized = true;
      debugPrint('Secure storage initialized successfully');
    } catch (e) {
      debugPrint('Error initializing secure storage: $e');
      rethrow;
    }
  }

  /// Store a string value
  Future<void> storeString(String key, String value) async {
    _checkInitialized();

    try {
      await _storage.write(key: key, value: value);
    } catch (e) {
      debugPrint('Error storing string in secure storage: $e');
      rethrow;
    }
  }

  /// Retrieve a string value
  Future<String?> getString(String key) async {
    _checkInitialized();

    try {
      return await _storage.read(key: key);
    } catch (e) {
      debugPrint('Error reading string from secure storage: $e');
      rethrow;
    }
  }

  /// Store a map (will be converted to JSON)
  Future<void> storeMap(String key, Map<String, dynamic> map) async {
    _checkInitialized();

    try {
      final jsonString = jsonEncode(map);
      await _storage.write(key: key, value: jsonString);
    } catch (e) {
      debugPrint('Error storing map in secure storage: $e');
      rethrow;
    }
  }

  /// Retrieve a map (will be parsed from JSON)
  Future<Map<String, dynamic>?> getMap(String key) async {
    _checkInitialized();

    try {
      final jsonString = await _storage.read(key: key);

      if (jsonString == null) {
        return null;
      }

      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error reading map from secure storage: $e');
      rethrow;
    }
  }

  /// Delete a value
  Future<void> delete(String key) async {
    _checkInitialized();

    try {
      await _storage.delete(key: key);
    } catch (e) {
      debugPrint('Error deleting from secure storage: $e');
      rethrow;
    }
  }

  /// Check if a key exists
  Future<bool> containsKey(String key) async {
    _checkInitialized();

    try {
      final allKeys = await _storage.readAll();
      return allKeys.containsKey(key);
    } catch (e) {
      debugPrint('Error checking key in secure storage: $e');
      rethrow;
    }
  }

  /// Clear all values
  Future<void> clearAll() async {
    _checkInitialized();

    try {
      await _storage.deleteAll();
    } catch (e) {
      debugPrint('Error clearing secure storage: $e');
      rethrow;
    }
  }

  /// Get all keys and values
  Future<Map<String, String>> getAll() async {
    _checkInitialized();

    try {
      return await _storage.readAll();
    } catch (e) {
      debugPrint('Error reading all from secure storage: $e');
      rethrow;
    }
  }

  /// Store the private key for a user
  Future<void> storePrivateKey(String userId, String privateKey) async {
    await storeString('private_key_$userId', privateKey);
  }

  /// Retrieve the private key for a user
  Future<String?> getPrivateKey(String userId) async {
    return await getString('private_key_$userId');
  }

  /// Delete the private key for a user
  Future<void> deletePrivateKey(String userId) async {
    await delete('private_key_$userId');
  }

  /// Check if the service is initialized
  void _checkInitialized() {
    if (!_isInitialized) {
      throw Exception(
          'Secure storage not initialized. Call initialize() first.');
    }
  }
}
