import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:provider/provider.dart';
import 'package:digital_identity_demo/services/firebase_service.dart';
import 'package:digital_identity_demo/services/firebase_firestore_service.dart';
import 'package:digital_identity_demo/screens/home/home_screen.dart';
import 'dart:math' as math;

class IdentityScreen extends StatefulWidget {
  const IdentityScreen({Key? key}) : super(key: key);

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _identityData;
  int _retryCount = 0;
  static const int _maxRetries = 3;

  @override
  void initState() {
    super.initState();
    _loadIdentityData();
  }

  Future<void> _loadIdentityData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Get services from provider
      final firebaseService =
          Provider.of<FirebaseService>(context, listen: false);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);

      // Check if user is authenticated
      final user = firebaseService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Fetch user's identity data from Firestore
      final data = await firestoreService.getUserIdentity(user.uid);

      if (mounted) {
        setState(() {
          _identityData = data;
          _isLoading = false;
          _retryCount = 0; // Reset retry count on success
        });
      }
    } catch (e) {
      debugPrint('Get identity error: $e');
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });

        // Auto-retry with exponential backoff for Firestore unavailable errors
        if (e.toString().contains('unavailable') && _retryCount < _maxRetries) {
          _retryCount++;
          final backoffSeconds = math.pow(2, _retryCount).toInt();
          debugPrint(
              'Retrying in $backoffSeconds seconds (attempt $_retryCount)');

          Future.delayed(Duration(seconds: backoffSeconds), () {
            if (mounted) {
              _loadIdentityData();
            }
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OneId'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadIdentityData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorView()
              : _identityData != null
                  ? _buildIdentityView()
                  : _buildEmptyView(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Navigate to create identity screen
          // This will be implemented in a future step
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildErrorView() {
    // Extract the error type and message for better display
    String errorType = 'Unknown Error';
    String errorMessage = _error ?? 'An unexpected error occurred';

    if (_error != null) {
      if (_error!.contains('cloud_firestore/unavailable')) {
        errorType = 'Firestore Unavailable';
        errorMessage =
            'The service is currently unavailable. This is a most likely a transient condition and may be corrected by retrying with a backoff.';
      } else if (_error!.contains('Provider')) {
        errorType = 'Provider Error';
        errorMessage =
            'There was an issue with the app configuration. Please restart the app.';
      }
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 60,
          ),
          const SizedBox(height: 16),
          Text(
            'Error loading identity',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              errorMessage,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _loadIdentityData,
            child: const Text('Retry'),
          ),
          if (errorType == 'Provider Error')
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HomeScreen(),
                    ),
                  );
                },
                child: const Text('Back to Home'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.person_outline,
            size: 84,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            'No Identity Found',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Create your OneId to get started',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              // Navigate to create identity screen
              // This will be implemented in a future step
            },
            child: const Text('Create Identity'),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // QR Code for identity
          Center(
            child: Column(
              children: [
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: QrImageView(
                      data: 'OneID:${_identityData!['id']}',
                      version: QrVersions.auto,
                      size: 200,
                      embeddedImage: const AssetImage(
                        'assets/images/oneid_logo.png',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your Digital ID',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (!Provider.of<FirestoreService>(context)
                    .isFirestoreAvailable)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.amber.shade700),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.cloud_off,
                              size: 16, color: Colors.amber.shade900),
                          const SizedBox(width: 8),
                          Text(
                            'Offline Mode',
                            style: TextStyle(color: Colors.amber.shade900),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Identity details
          ..._buildIdentityFields(),
        ],
      ),
    );
  }

  List<Widget> _buildIdentityFields() {
    return [
      _buildIdentityField('Full Name', _identityData!['fullName']),
      _buildIdentityField('Date of Birth', _identityData!['dateOfBirth']),
      _buildIdentityField('Address', _identityData!['address']),
      _buildIdentityField('Phone Number', _identityData!['phoneNumber']),
      _buildIdentityField('Email', _identityData!['email']),
      _buildIdentityField('Government ID', _identityData!['govtId']),
      _buildIdentityField(
          'Verification Status', _identityData!['verificationStatus']),
    ];
  }

  Widget _buildIdentityField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: Colors.grey.shade300),
        ],
      ),
    );
  }
}
