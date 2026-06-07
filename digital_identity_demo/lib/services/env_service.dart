import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Service to manage environment variables
class EnvService {
  bool _isInitialized = false;

  /// Whether the service is initialized
  bool get isInitialized => _isInitialized;

  /// Private constructor for singleton pattern
  EnvService._();

  /// Singleton instance
  static final EnvService _instance = EnvService._();

  /// Factory constructor to return the singleton instance
  factory EnvService() => _instance;

  /// Initialize the environment service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await dotenv.load();
      _isInitialized = true;

      // Log loaded environment variables (but hide sensitive info)
      final availableKeys = dotenv.env.keys.toList();
      debugPrint(
          'Environment variables loaded successfully. Available keys: ${availableKeys.join(', ')}');

      // Validate critical Firebase configurations
      _validateFirebaseConfig();
    } catch (e) {
      debugPrint('Failed to load environment variables: $e');
      // Don't rethrow to allow app to continue without env vars
      // We'll provide fallbacks for essential values
    }
  }

  /// Validate essential Firebase configuration
  void _validateFirebaseConfig() {
    final missingKeys = <String>[];

    if (firebaseApiKey.isEmpty) missingKeys.add('FIREBASE_API_KEY');
    if (firebaseProjectId.isEmpty) missingKeys.add('FIREBASE_PROJECT_ID');
    if (firebaseMessagingSenderId.isEmpty) {
      missingKeys.add('FIREBASE_MESSAGING_SENDER_ID');
    }
    if (firebaseAppId.isEmpty) missingKeys.add('FIREBASE_APP_ID');

    if (missingKeys.isNotEmpty) {
      debugPrint(
          '⚠️ Warning: Missing critical Firebase configuration: ${missingKeys.join(', ')}');
      debugPrint(
          'The app will use placeholder values which will not work with real Firebase services.');
    }
  }

  /// Get a string value from environment
  String getString(String key, {String defaultValue = ''}) {
    _checkInitialized();
    return dotenv.env[key] ?? defaultValue;
  }

  /// Get a boolean value from environment
  bool getBool(String key, {bool defaultValue = false}) {
    _checkInitialized();
    final value = dotenv.env[key];
    if (value == null) return defaultValue;

    return value.toLowerCase() == 'true';
  }

  /// Get an integer value from environment
  int getInt(String key, {int defaultValue = 0}) {
    _checkInitialized();
    final value = dotenv.env[key];
    if (value == null) return defaultValue;

    return int.tryParse(value) ?? defaultValue;
  }

  /// Get a double value from environment
  double getDouble(String key, {double defaultValue = 0.0}) {
    _checkInitialized();
    final value = dotenv.env[key];
    if (value == null) return defaultValue;

    return double.tryParse(value) ?? defaultValue;
  }

  /// Get a list value from environment (comma separated)
  List<String> getList(String key, {List<String> defaultValue = const []}) {
    _checkInitialized();
    final value = dotenv.env[key];
    if (value == null || value.isEmpty) return defaultValue;

    return value.split(',').map((e) => e.trim()).toList();
  }

  /// Get a boolean value from environment variables
  bool hasValue(String key) {
    _checkInitialized();
    return dotenv.env.containsKey(key);
  }

  /// Get all environment variables
  Map<String, String> getAll() {
    _checkInitialized();
    return dotenv.env;
  }

  /// Set an environment variable (useful for testing)
  void setEnvironmentValue(String key, String value) {
    _checkInitialized();
    dotenv.env[key] = value;
  }

  /// Check if the service is initialized
  void _checkInitialized() {
    if (!_isInitialized) {
      debugPrint('Warning: EnvService used before initialization');
    }
  }

  // Firebase Configuration Getters

  /// Firebase API Key
  String get firebaseApiKey => getString('FIREBASE_API_KEY');

  /// Firebase Auth Domain
  String get firebaseAuthDomain => getString('FIREBASE_AUTH_DOMAIN');

  /// Firebase Project ID
  String get firebaseProjectId => getString('FIREBASE_PROJECT_ID');

  /// Firebase Storage Bucket
  String get firebaseStorageBucket => getString('FIREBASE_STORAGE_BUCKET');

  /// Firebase Messaging Sender ID
  String get firebaseMessagingSenderId =>
      getString('FIREBASE_MESSAGING_SENDER_ID');

  /// Firebase App ID
  String get firebaseAppId => getString('FIREBASE_APP_ID');

  /// Firebase Measurement ID
  String get firebaseMeasurementId => getString('FIREBASE_MEASUREMENT_ID');

  /// Firebase Android Client ID
  String get firebaseAndroidClientId => getString('FIREBASE_ANDROID_CLIENT_ID');

  /// Firebase iOS Client ID
  String get firebaseIosClientId => getString('FIREBASE_IOS_CLIENT_ID');

  // Web3 Configuration Getters

  /// Blockchain Network URL
  String get blockchainNetworkUrl => getString('BLOCKCHAIN_NETWORK_URL',
      defaultValue: 'https://mainnet.infura.io/v3/your-infura-key');

  /// Smart Contract Address
  String get contractAddress => getString('CONTRACT_ADDRESS',
      defaultValue: '0x0000000000000000000000000000000000000000');

  /// Gas Price (in gwei)
  int get gasPrice => getInt('GAS_PRICE', defaultValue: 20);

  /// Gas Limit
  int get gasLimit => getInt('GAS_LIMIT', defaultValue: 100000);

  // App Configuration Getters

  /// Application Environment (dev, staging, prod)
  String get appEnvironment => getString('APP_ENV', defaultValue: 'dev');

  /// Debug Mode
  bool get debugMode => getBool('DEBUG_MODE', defaultValue: false);

  /// API Base URL
  String get apiBaseUrl =>
      getString('API_BASE_URL', defaultValue: 'https://api.example.com');

  /// Enable Analytics
  bool get enableAnalytics => getBool('ENABLE_ANALYTICS', defaultValue: true);

  /// Default Language
  String get defaultLanguage =>
      getString('DEFAULT_LANGUAGE', defaultValue: 'en');

  /// Supported Languages
  List<String> get supportedLanguages =>
      getList('SUPPORTED_LANGUAGES', defaultValue: ['en', 'hi', 'mr']);
}
