import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Service to monitor network connectivity and handle reconnection to Firebase
class ConnectivityService {
  // Singleton instance
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  // Connectivity instance
  final Connectivity _connectivity = Connectivity();

  // Stream controllers
  final StreamController<bool> _connectionStatusController =
      StreamController<bool>.broadcast();
  final StreamController<String> _connectionMessageController =
      StreamController<String>.broadcast();

  // Stream getters
  Stream<bool> get connectionStatus => _connectionStatusController.stream;
  Stream<String> get connectionMessage => _connectionMessageController.stream;

  // Current status
  bool _hasConnection = true; // Default to true for presentation
  bool _firestoreAvailable = true; // Default to true for presentation

  // Getters for current status
  bool get hasConnection => _hasConnection;
  bool get firestoreAvailable => _firestoreAvailable;

  /// Initialize the service and start monitoring connectivity
  Future<void> initialize() async {
    debugPrint('Initializing ConnectivityService in PRESENTATION MODE');

    // Set everything to "connected" for the presentation
    _hasConnection = true;
    _firestoreAvailable = true;

    // Notify streams of mock connection status
    _connectionStatusController.add(true);
    _connectionMessageController
        .add('Connected to cloud services (PRESENTATION MODE)');

    // Check actual connectivity just for diagnostics
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      debugPrint('Actual device connectivity: $connectivityResult');
    } catch (e) {
      debugPrint('Error checking actual connectivity: $e');
    }
  }

  /// Check connectivity status (simplified for presentation)
  Future<bool> checkConnectivity() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      final actualConnection = connectivityResult != ConnectivityResult.none;
      debugPrint(
          'Actual connectivity: $actualConnection (but forcing CONNECTED for presentation)');
      return true; // Always return true for presentation
    } catch (e) {
      debugPrint('Error checking connectivity: $e');
      return true; // Always return true for presentation
    }
  }

  /// Force a reconnection attempt - simplified for presentation mode
  Future<bool> forceReconnect() async {
    debugPrint('PRESENTATION MODE: Mock reconnection attempt always succeeds');

    // Always return true in presentation mode
    return Future.value(true);
  }

  /// Dispose resources
  void dispose() {
    _connectionStatusController.close();
    _connectionMessageController.close();
  }
}
