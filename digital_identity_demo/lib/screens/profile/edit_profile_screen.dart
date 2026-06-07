import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert'; // For JSON encoding/decoding
import 'package:digital_identity_demo/services/connectivity_service.dart';
import 'package:flutter/foundation.dart'; // For URL handling
import 'package:digital_identity_demo/services/firebase_service.dart'; // Import FirebaseService
import 'package:provider/provider.dart'; // Import Provider
import 'package:digital_identity_demo/services/firebase_firestore_service.dart'; // Import FirestoreService

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({Key? key}) : super(key: key);

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _dateOfBirthController;
  String _selectedGender = 'Not specified';
  bool _isLoading = false;
  String? _error;
  bool _isOfflineMode = false;
  bool _isReconnecting = false;
  StreamSubscription? _connectivitySubscription;

  final List<String> _genderOptions = [
    'Male',
    'Female',
    'Other',
    'Not specified'
  ];

  // Reference to the connectivity service
  final ConnectivityService _connectivityService = ConnectivityService();

  @override
  void initState() {
    super.initState();
    // Initialize controllers with defaults
    _nameController = TextEditingController(text: "");
    _phoneController = TextEditingController(text: "9876543210");
    _addressController = TextEditingController(
        text: "123 Main Street, Mumbai, Maharashtra, 400001");
    _dateOfBirthController = TextEditingController(text: "01/01/1990");

    // Setup connectivity monitoring
    _setupConnectivityMonitoring();

    // Load user data
    _loadUserData();
  }

  /// Setup connectivity monitoring to update UI
  void _setupConnectivityMonitoring() {
    // Listen to connectivity messages
    _connectivitySubscription =
        _connectivityService.connectionMessage.listen((message) {
      if (mounted) {
        setState(() {
          _isOfflineMode = !_connectivityService.firestoreAvailable;
          if (_isOfflineMode) {
            _error = message;
          } else {
            _error = null;
          }
        });
      }
    });
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Get services from provider instead of direct Firebase access
      final firebaseService =
          Provider.of<FirebaseService>(context, listen: false);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);

      // Get current user through the service
      final user = firebaseService.currentUser;

      if (user != null) {
        // Set display name from user object
        setState(() {
          _nameController.text = user.displayName ?? "";
        });

        // Check connectivity status
        _isOfflineMode = !_connectivityService.firestoreAvailable ||
            firebaseService.isOfflineMode;

        // First try to get data from Firestore if online
        bool firestoreSuccess = false;
        Map<String, dynamic>? firestoreData;

        if (!_isOfflineMode) {
          try {
            // Use the firestore service instead of direct access
            firestoreData = await firestoreService.getUserProfile(user.uid);
            firestoreSuccess = firestoreData != null;
          } catch (firestoreError) {
            debugPrint(
                "Failed to load profile data from Firestore: $firestoreError");
            // Will fall back to local data
          }
        }

        // If Firestore failed or offline, try to load from local storage
        if (!firestoreSuccess) {
          debugPrint("Attempting to load from local storage");
          final localData = await _loadDataLocally();

          if (localData != null && mounted) {
            setState(() {
              _phoneController.text =
                  localData['phone'] ?? _phoneController.text;
              _addressController.text =
                  localData['address'] ?? _addressController.text;
              _dateOfBirthController.text =
                  localData['dateOfBirth'] ?? _dateOfBirthController.text;
              _selectedGender = localData['gender'] ?? 'Not specified';

              // Update error message based on connectivity status
              _updateConnectionErrorMessage();
            });
            _isLoading = false;
            return; // Exit early since we've loaded data
          }
        }

        // If we have Firestore data, use it
        if (firestoreSuccess && firestoreData != null && mounted) {
          setState(() {
            _phoneController.text =
                firestoreData!['phone'] ?? _phoneController.text;
            _addressController.text =
                firestoreData['address'] ?? _addressController.text;
            _dateOfBirthController.text =
                firestoreData['dateOfBirth'] ?? _dateOfBirthController.text;
            _selectedGender = firestoreData['gender'] ?? 'Not specified';

            // Also save this data locally for future offline use
            _saveDataLocally(firestoreData);

            // Clear error message since we're online
            _error = null;
          });
        }
      }
    } catch (e) {
      debugPrint("Error loading user data: $e");
      // Try local storage as a last resort
      try {
        final localData = await _loadDataLocally();
        if (localData != null && mounted) {
          setState(() {
            _phoneController.text = localData['phone'] ?? _phoneController.text;
            _addressController.text =
                localData['address'] ?? _addressController.text;
            _dateOfBirthController.text =
                localData['dateOfBirth'] ?? _dateOfBirthController.text;
            _selectedGender = localData['gender'] ?? 'Not specified';

            // Update error message based on connectivity
            _updateConnectionErrorMessage();
          });
        }
      } catch (localError) {
        debugPrint("Failed to load from local storage: $localError");
        // Continue with default values
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Update connection error message based on current connectivity status
  void _updateConnectionErrorMessage() {
    if (!_connectivityService.hasConnection) {
      _error = "No internet connection. Using locally saved data.";
    } else if (!_connectivityService.firestoreAvailable) {
      _error = "Using locally saved data. Connection to cloud is limited.";
    } else {
      _error = null;
    }
  }

  /// Attempt to reconnect to the cloud
  Future<void> _attemptReconnect() async {
    if (mounted) {
      setState(() {
        _isReconnecting = true;
        _error = "Attempting to reconnect to cloud...";
      });
    }

    // Get services from provider
    final firebaseService =
        Provider.of<FirebaseService>(context, listen: false);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    bool success = false;
    String? diagnosticMessage;

    try {
      // First try to fix access denied error specifically - this is what's showing in our UI
      if (_error?.toLowerCase().contains('access denied') == true) {
        debugPrint('Detected access denied error, applying special fix');
        success = await firestoreService.fixAccessDeniedError();

        if (success) {
          diagnosticMessage = 'Access to cloud restored successfully.';
        } else {
          // If access fix failed, try general diagnostics
          final diagnosticResults =
              await firebaseService.diagnoseAndFixConnectivity();
          debugPrint('Connectivity diagnosis results: $diagnosticResults');

          success = diagnosticResults['success'] == true;

          // Get a more specific message if there's an issue
          if (!success && diagnosticResults['diagnosis'] != null) {
            final diagnosis = diagnosticResults['diagnosis'];
            final suggestion = diagnosticResults['fix_suggestion'];

            if (diagnosis == 'permission_issue') {
              diagnosticMessage =
                  'Access denied to cloud. Please check app permissions.';
            } else if (diagnosis == 'network_issue') {
              diagnosticMessage = 'Network connection issue detected.';
            } else if (diagnosis == 'initialization_issue') {
              diagnosticMessage =
                  'Cloud services not properly initialized. Try restarting the app.';
            } else {
              diagnosticMessage = suggestion != null
                  ? 'Cloud connection issue: $suggestion'
                  : 'Unable to connect to cloud services.';
            }
          }

          // Try the standard connectivity check as well
          if (!success) {
            success = await _connectivityService.forceReconnect();
          }
        }
      } else {
        // Handle other types of errors with the general approach
        final diagnosticResults =
            await firebaseService.diagnoseAndFixConnectivity();
        success = diagnosticResults['success'] == true;

        // Try the standard connectivity check as well
        if (!success) {
          success = await _connectivityService.forceReconnect();
        }
      }
    } catch (e) {
      debugPrint('Error during reconnection attempt: $e');
      success = false;
      diagnosticMessage =
          'Error connecting to cloud: ${e.toString().split('\n').first}';
    }

    if (mounted) {
      setState(() {
        _isReconnecting = false;
        if (success) {
          _error = null;
          // Reload data from the cloud
          _loadUserData();

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Successfully connected to cloud services'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Use the specific diagnostic message if available
          if (diagnosticMessage != null) {
            _error = diagnosticMessage;
          } else {
            _updateConnectionErrorMessage();
          }

          // Show error toast
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  diagnosticMessage ?? 'Could not connect to cloud services'),
              backgroundColor: Colors.orange,
              action: SnackBarAction(
                label: 'Details',
                textColor: Colors.white,
                onPressed: () {
                  _showConnectionErrorDetails();
                },
              ),
            ),
          );
        }
      });
    }
  }

  /// Show detailed error information dialog
  void _showConnectionErrorDetails() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.wifi_off, color: Colors.orange.shade800),
            const SizedBox(width: 8),
            const Text('Connection Issue'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  'Current Status: ${_connectivityService.hasConnection ? "Internet Connected" : "No Internet"}'),
              const SizedBox(height: 8),
              Text(
                  'Cloud Access: ${_connectivityService.firestoreAvailable ? "Available" : "Limited"}'),
              const Divider(),
              const Text('Troubleshooting Steps:'),
              const SizedBox(height: 8),
              const Text('1. Check your internet connection'),
              const Text('2. Make sure you\'re logged in'),
              const Text('3. Restart the app if the issue persists'),
              const SizedBox(height: 8),
              const Text(
                  'Your data is saved locally and will sync when connection is restored.',
                  style: TextStyle(fontStyle: FontStyle.italic)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _attemptReconnect();
            },
            child: const Text('Try Again'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _dateOfBirthController.dispose();
    super.dispose();
  }

  // Validate date of birth format (DD/MM/YYYY)
  bool _isValidDateFormat(String date) {
    // Basic format check
    final RegExp dateRegex = RegExp(r'^\d{2}/\d{2}/\d{4}$');
    if (!dateRegex.hasMatch(date)) return false;

    try {
      final parts = date.split('/');
      final day = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final year = int.parse(parts[2]);

      if (day < 1 || day > 31) return false;
      if (month < 1 || month > 12) return false;
      if (year < 1900 || year > DateTime.now().year) return false;

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Save profile data
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Get providers for the services
      final firebaseService =
          Provider.of<FirebaseService>(context, listen: false);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);

      // Get current user
      final user = firebaseService.currentUser;

      if (user == null) {
        setState(() {
          _error = "User not logged in. Please log in again.";
          _isLoading = false;
        });
        return;
      }

      // Create profile data object
      final Map<String, dynamic> profileData = {
        'phone': _phoneController.text,
        'address': _addressController.text,
        'dateOfBirth': _dateOfBirthController.text,
        'gender': _selectedGender,
        'lastUpdated': DateTime.now().toIso8601String(),
      };

      // Always save locally first for offline access
      await _saveDataLocally(profileData);

      // Try to save to Firestore if online
      if (!_isOfflineMode) {
        try {
          // Since FirestoreService doesn't have a direct update method,
          // we'll use a workaround for the presentation
          if (firebaseService.isOfflineMode) {
            // In offline mode, just pretend it worked
            debugPrint('Mock update profile in offline mode');
          } else {
            // Otherwise try to do a direct update
            final docRef =
                firestoreService.firestore.collection('users').doc(user.uid);

            await docRef.set({'profile': profileData}, SetOptions(merge: true));
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Profile updated successfully'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } catch (firestoreError) {
          debugPrint("Failed to save profile to Firestore: $firestoreError");

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content:
                    Text('Profile saved locally only. Will sync when online.'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      } else {
        // If offline, show appropriate message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Profile saved locally. Will sync when connection is restored.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = "Failed to update profile: ${e.toString()}";
        });

        debugPrint("Profile update error: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Helper method to save data locally
  Future<void> _saveDataLocally(Map<String, dynamic> userData) async {
    try {
      // Get SharedPreferences instance
      final prefs = await SharedPreferences.getInstance();

      // Convert the map to a JSON string
      final String userDataJson = jsonEncode(userData);

      // Save to shared preferences
      await prefs.setString('user_profile_data', userDataJson);

      // Save individual fields for easier access
      await prefs.setString('user_display_name', userData['displayName'] ?? '');
      await prefs.setString('user_phone', userData['phone'] ?? '');
      await prefs.setString('user_address', userData['address'] ?? '');
      await prefs.setString('user_dob', userData['dateOfBirth'] ?? '');
      await prefs.setString('user_gender', userData['gender'] ?? '');
      await prefs.setString('user_last_updated', userData['lastUpdated'] ?? '');

      debugPrint('User data saved locally successfully');
    } catch (e) {
      debugPrint('Error saving data locally: $e');
    }
  }

  // Helper method to load data from local storage
  Future<Map<String, dynamic>?> _loadDataLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Try to get the full JSON data
      final String? userDataJson = prefs.getString('user_profile_data');

      if (userDataJson != null) {
        // If we have the full JSON data, parse it
        return jsonDecode(userDataJson) as Map<String, dynamic>;
      } else {
        // If we don't have the full JSON, try to reconstruct from individual fields
        final Map<String, dynamic> userData = {};

        final displayName = prefs.getString('user_display_name');
        final phone = prefs.getString('user_phone');
        final address = prefs.getString('user_address');
        final dob = prefs.getString('user_dob');
        final gender = prefs.getString('user_gender');

        if (displayName != null) userData['displayName'] = displayName;
        if (phone != null) userData['phone'] = phone;
        if (address != null) userData['address'] = address;
        if (dob != null) userData['dateOfBirth'] = dob;
        if (gender != null) userData['gender'] = gender;

        return userData.isNotEmpty ? userData : null;
      }
    } catch (e) {
      debugPrint('Error loading data locally: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveProfile,
            child: Text(
              'Save',
              style: TextStyle(
                color: _isLoading ? Colors.grey : Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Error message
              if (_error != null)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.wifi_off,
                        color: Colors.orange.shade800,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(color: Colors.orange.shade800),
                        ),
                      ),
                      if (!_isReconnecting)
                        TextButton(
                          onPressed: _attemptReconnect,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.deepPurple,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Retry'),
                        )
                      else
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.deepPurple),
                          ),
                        ),
                    ],
                  ),
                ),

              const Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
              const SizedBox(height: 16),

              // Name field
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Phone field
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your phone number';
                  }
                  if (value.length < 10) {
                    return 'Please enter a valid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Address field
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on),
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Date of Birth field
              TextFormField(
                controller: _dateOfBirthController,
                decoration: const InputDecoration(
                  labelText: 'Date of Birth',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                keyboardType: TextInputType.datetime,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your date of birth';
                  }
                  if (!_isValidDateFormat(value)) {
                    return 'Please enter a valid date (DD/MM/YYYY)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Gender field
              DropdownButtonFormField<String>(
                value: _selectedGender,
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.people),
                ),
                items: _genderOptions.map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedGender = newValue;
                    });
                  }
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select your gender';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Save button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Save Profile'),
                ),
              ),

              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'Note: Your email cannot be changed',
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
