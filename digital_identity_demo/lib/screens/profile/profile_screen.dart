import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:digital_identity_demo/services/firebase_service.dart';
import 'package:digital_identity_demo/services/firebase_firestore_service.dart';
import 'package:digital_identity_demo/screens/profile/edit_profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:digital_identity_demo/screens/identity/document_view_screen.dart';
import 'package:digital_identity_demo/services/firebase_debug_helper.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _phone;
  String? _address;
  String? _dateOfBirth;
  String? _gender;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Helper method to load data from local storage
  Future<Map<String, dynamic>?> _loadDataFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Try to get the full JSON data
      final String? userDataJson = prefs.getString('user_profile_data');

      if (userDataJson != null) {
        debugPrint('Loading profile from local storage JSON');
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

        debugPrint('Loading profile from local storage individual fields');
        return userData.isNotEmpty ? userData : null;
      }
    } catch (e) {
      debugPrint('Error loading data from local storage: $e');
      return null;
    }
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final firebaseService =
          Provider.of<FirebaseService>(context, listen: false);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);
      final user = firebaseService.currentUser;

      bool dataLoaded = false;

      if (user != null) {
        // First try to get data from Firestore
        try {
          final userData = await firestoreService
              .getUserProfile(user.uid)
              .timeout(const Duration(seconds: 10));

          if (userData != null && mounted) {
            setState(() {
              _phone = userData['phone'] as String? ?? "9876543210";
              _address = userData['address'] as String? ??
                  "123 Main Street, Mumbai, Maharashtra, 400001";
              _dateOfBirth = userData['dateOfBirth'] as String? ?? "01/01/1990";
              _gender = userData['gender'] as String? ?? "Not specified";
              dataLoaded = true;
            });
          }
        } catch (firestoreError) {
          debugPrint('Firestore error: $firestoreError');
          // Fall back to local data
        }
      }

      // If Firestore failed or there was no user, try local storage
      if (!dataLoaded) {
        debugPrint('Trying to load profile from local storage');
        final localData = await _loadDataFromLocal();

        if (localData != null && mounted) {
          setState(() {
            _phone = localData['phone'] ?? "9876543210";
            _address = localData['address'] ??
                "123 Main Street, Mumbai, Maharashtra, 400001";
            _dateOfBirth = localData['dateOfBirth'] ?? "01/01/1990";
            _gender = localData['gender'] ?? "Not specified";
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Using locally saved profile data (offline mode)'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
      // Use default values if there's an error
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Function to calculate age from date of birth
  int _calculateAge(String dob) {
    try {
      final List<String> parts = dob.split('/');
      if (parts.length != 3) return 0;

      final DateTime birthDate = DateTime(
        int.parse(parts[2]), // Year
        int.parse(parts[1]), // Month
        int.parse(parts[0]), // Day
      );

      final DateTime today = DateTime.now();
      int age = today.year - birthDate.year;

      // Adjust age if birthday hasn't occurred yet this year
      if (today.month < birthDate.month ||
          (today.month == birthDate.month && today.day < birthDate.day)) {
        age--;
      }

      return age > 0 ? age : 0;
    } catch (e) {
      return 0;
    }
  }

  // Helper method to load document data from Firestore
  Future<List<Map<String, dynamic>>> _loadUserDocuments() async {
    try {
      final firebaseService =
          Provider.of<FirebaseService>(context, listen: false);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);
      final user = firebaseService.currentUser;

      if (user == null) return [];

      // Try to get user document from Firestore
      try {
        final docSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get()
            .timeout(const Duration(seconds: 10));

        if (!docSnapshot.exists) return [];

        final data = docSnapshot.data();
        if (data == null || !data.containsKey('documents')) return [];

        // Extract documents from the data
        final documents = data['documents'] as Map<String, dynamic>;

        // Convert to a list for easier display
        final List<Map<String, dynamic>> documentsList = [];
        documents.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            documentsList.add(value);
          }
        });

        return documentsList;
      } catch (e) {
        debugPrint('Error loading documents: $e');
        return [];
      }
    } catch (e) {
      debugPrint('Error in _loadUserDocuments: $e');
      return [];
    }
  }

  // Helper method to mask ID numbers for privacy
  String _maskIdNumber(String idNumber) {
    if (idNumber.isEmpty) return '';
    if (idNumber.length <= 4) return idNumber;

    // Keep first 2 and last 2 characters, mask the rest
    final first = idNumber.substring(0, 2);
    final last = idNumber.substring(idNumber.length - 2);
    final masked = '*' * (idNumber.length - 4);

    return '$first$masked$last';
  }

  /// Attempt to repair Firebase connectivity and restore service
  Future<void> _tryToReconnect() async {
    setState(() {
      _isLoading = true;
      _errorMessage = 'Attempting to restore connection...';
    });

    try {
      // Run diagnostics to check Firebase services
      await FirebaseDebugHelper.runDiagnostics();

      // Check if the firestore service is operational
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);

      // Try to fetch profile data again - this will also test connectivity
      try {
        await _fetchProfileData();

        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _errorMessage = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Connection restored!'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (fetchError) {
        // If we can't fetch data, use offline mode
        // Load from local storage as fallback
        await _loadProfileFromLocal();

        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _errorMessage = null;
        });

        // Show offline message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Operating in offline mode with locally saved data.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to restore connection: $e';
      });
    }
  }

  /// Load profile data from local storage
  Future<void> _loadProfileFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileJson = prefs.getString('user_profile_data');

      if (profileJson != null) {
        final profileData = json.decode(profileJson);

        setState(() {
          _phone = profileData['phone'] ?? "9876543210";
          _address = profileData['address'] ??
              "123 Main Street, Mumbai, Maharashtra, 400001";
          _dateOfBirth = profileData['dateOfBirth'] ?? "01/01/1990";
          _gender = profileData['gender'] ?? "Not specified";
        });
      }
    } catch (e) {
      debugPrint('Error loading profile from local storage: $e');
    }
  }

  /// Save profile data to local storage
  Future<void> _saveProfileToLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileData = {
        'phone': _phone,
        'address': _address,
        'dateOfBirth': _dateOfBirth,
        'gender': _gender,
        'savedAt': DateTime.now().toIso8601String(),
      };

      await prefs.setString('user_profile_data', json.encode(profileData));
    } catch (e) {
      debugPrint('Error saving profile to local storage: $e');
    }
  }

  Future<void> _fetchProfileData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final firebaseService =
          Provider.of<FirebaseService>(context, listen: false);
      final user = firebaseService.currentUser;

      if (user == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'User not authenticated';
        });
        return;
      }

      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);
      final userData = await firestoreService.getUserDocument(user.uid);

      if (userData.exists) {
        final data = userData.data() as Map<String, dynamic>;
        final profile = data['profile'] as Map<String, dynamic>? ?? {};

        setState(() {
          _phone = profile['phone'] ?? "Not provided";
          _address = profile['address'] ?? "Not provided";
          _dateOfBirth = profile['dateOfBirth'] ?? "Not provided";
          _gender = profile['gender'] ?? "Not specified";
          _isLoading = false;
        });

        // Save to local storage for offline access
        await _saveProfileToLocal();
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Profile data not found';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Error fetching profile: $e';
      });

      // Try to load from local storage as fallback
      await _loadProfileFromLocal();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get Firebase service
    final firebaseService =
        Provider.of<FirebaseService>(context, listen: false);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    final user = firebaseService.currentUser;

    // Check connection status
    final bool isOffline = firebaseService.isOfflineMode ||
        (firestoreService is FirestoreService &&
            firestoreService.isOfflineMode);
    final String connectionStatus =
        isOffline ? 'offline' : (_errorMessage != null ? 'error' : 'online');

    // User information with fallbacks
    final String displayName = user?.displayName ?? "John Doe";
    final String email = user?.email ?? "john.doe@example.com";
    final String phone = _phone ?? "9876543210";
    final String address =
        _address ?? "123 Main Street, Mumbai, Maharashtra, 400001";
    final String dateOfBirth = _dateOfBirth ?? "01/01/1990";
    final String gender = _gender ?? "Not specified";
    final int age = _calculateAge(dateOfBirth);

    return WillPopScope(
      onWillPop: () async {
        Navigator.of(context).pop();
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          title: const Text('My Profile'),
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, size: 28),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          actions: [
            // Add a refresh button to reload data
            if (_errorMessage != null || isOffline)
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => _tryToReconnect(),
                tooltip: 'Try to reconnect',
              ),
          ],
          elevation: 0,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: Column(
                  children: [
                    // Display offline/error banner if needed
                    if (connectionStatus != 'online')
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        color: connectionStatus == 'offline'
                            ? Colors.orange
                            : Colors.red,
                        child: Row(
                          children: [
                            Icon(
                              connectionStatus == 'offline'
                                  ? Icons.cloud_off
                                  : Icons.error_outline,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                connectionStatus == 'offline'
                                    ? 'Using locally saved data. Connection to cloud is limited.'
                                    : 'Error: $_errorMessage',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            TextButton(
                              onPressed: _tryToReconnect,
                              child: const Text(
                                'TRY FIX',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Top profile section with purple background
                    Container(
                      color: Colors.deepPurple,
                      width: double.infinity,
                      padding: const EdgeInsets.only(bottom: 24.0),
                      child: Column(
                        children: [
                          // Profile image
                          Container(
                            margin: const EdgeInsets.only(top: 16.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 4.0,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: Colors.white,
                              child: Text(
                                displayName.isNotEmpty
                                    ? displayName[0].toUpperCase()
                                    : 'U',
                                style: const TextStyle(
                                  fontSize: 40,
                                  color: Colors.deepPurple,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // User name
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Email
                          Text(
                            email,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Edit profile button
                          SizedBox(
                            width: 200,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const EditProfileScreen(),
                                  ),
                                ).then((result) {
                                  // Refresh the profile if data was updated
                                  if (result == true) {
                                    _loadUserData();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Profile updated successfully'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                });
                              },
                              icon: const Icon(Icons.edit),
                              label: const Text('Edit Profile'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.deepPurple,
                                elevation: 2,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Main content in a scrollable area
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // Personal Information
                          const SectionHeader(title: 'Personal Information'),

                          InfoCard(
                              icon: Icons.person,
                              label: 'Full Name',
                              value: displayName),
                          InfoCard(
                              icon: Icons.email,
                              label: 'Email Address',
                              value: email),
                          InfoCard(
                              icon: Icons.phone,
                              label: 'Phone Number',
                              value: phone),
                          InfoCard(
                              icon: Icons.cake,
                              label: 'Date of Birth',
                              value: dateOfBirth),
                          InfoCard(
                              icon: Icons.calendar_today,
                              label: 'Age',
                              value: "$age years"),
                          InfoCard(
                              icon: Icons.people,
                              label: 'Gender',
                              value: gender),
                          InfoCard(
                              icon: Icons.location_on,
                              label: 'Address',
                              value: address),

                          // Identity documents
                          const SectionHeader(title: 'Identity Documents'),

                          FutureBuilder<List<Map<String, dynamic>>>(
                            future: _loadUserDocuments(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16.0),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }

                              if (snapshot.hasError) {
                                return Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Text(
                                    'Error loading documents: ${snapshot.error}',
                                    style: const TextStyle(color: Colors.red),
                                  ),
                                );
                              }

                              final documents = snapshot.data ?? [];

                              if (documents.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: Text(
                                    'No documents uploaded yet. Add a government ID to verify your identity.',
                                    style: TextStyle(
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey,
                                    ),
                                  ),
                                );
                              }

                              return Column(
                                children: documents.map((doc) {
                                  final String idType =
                                      doc['idType'] as String? ?? 'Unknown ID';
                                  final String status =
                                      doc['status'] as String? ?? 'Unknown';
                                  final String idNumber =
                                      doc['idNumber'] as String? ?? '';
                                  final String maskedIdNumber =
                                      _maskIdNumber(idNumber);
                                  final String imageUrl =
                                      doc['documentImageUrl'] as String? ?? '';

                                  IconData icon;
                                  Color color;

                                  if (status == 'Verified') {
                                    icon = Icons.verified;
                                    color = Colors.green;
                                  } else if (status == 'Rejected') {
                                    icon = Icons.cancel;
                                    color = Colors.red;
                                  } else if (status == 'Pending Verification') {
                                    icon = Icons.pending_actions;
                                    color = Colors.orange;
                                  } else {
                                    icon = Icons.help_outline;
                                    color = Colors.grey;
                                  }

                                  return DocumentCard(
                                    name: idType,
                                    status: status,
                                    icon: icon,
                                    color: color,
                                    hasImage: imageUrl.isNotEmpty ||
                                        (doc['hasLocalImage'] == true),
                                    subtitle: maskedIdNumber,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              DocumentViewScreen(document: doc),
                                        ),
                                      );
                                    },
                                  );
                                }).toList(),
                              );
                            },
                          ),

                          // Add button for new document when no docs exist
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8, horizontal: 0),
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(context, '/upload_id');
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Add Government ID'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 16),
                              ),
                            ),
                          ),

                          // Additional Sections
                          const SectionHeader(title: 'Security & Privacy'),

                          SettingsCard(
                            items: [
                              SettingsItem(
                                icon: Icons.security,
                                title: 'Password & Security',
                                subtitle: 'Set up 2-factor authentication',
                                iconColor: Colors.blue,
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Security settings coming soon')),
                                  );
                                },
                              ),
                              SettingsItem(
                                icon: Icons.privacy_tip,
                                title: 'Privacy Settings',
                                subtitle:
                                    'Control who can see your information',
                                iconColor: Colors.purple,
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Privacy settings coming soon')),
                                  );
                                },
                              ),
                            ],
                          ),

                          // Preferences Section
                          const SectionHeader(title: 'Preferences'),

                          SettingsCard(
                            items: [
                              SettingsItem(
                                icon: Icons.language,
                                title: 'Language',
                                subtitle: 'English',
                                iconColor: Colors.green,
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Language settings coming soon')),
                                  );
                                },
                              ),
                              SettingsItem(
                                icon: Icons.notifications,
                                title: 'Notifications',
                                subtitle: 'Manage alerts and notifications',
                                iconColor: Colors.orange,
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Notification settings coming soon')),
                                  );
                                },
                              ),
                            ],
                          ),

                          // Sign out button
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 24, horizontal: 8),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    await firebaseService.signOut();
                                    // AuthenticationWrapper will handle navigation
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error signing out: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.logout),
                                label: const Text('Sign Out'),
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  foregroundColor: Colors.red,
                                ),
                              ),
                            ),
                          ),

                          // App Information
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Column(
                                children: [
                                  Text(
                                    'OneId',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Version 1.0.0',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  SizedBox(height: 16),
                                ],
                              ),
                            ),
                          ),

                          // Connection recovery button
                          if (_errorMessage != null || isOffline)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 24.0),
                              child: ElevatedButton.icon(
                                onPressed: _tryToReconnect,
                                icon: const Icon(Icons.cloud_sync),
                                label: const Text('Reconnect to Firebase'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepPurple,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

// Reusable components to maintain clean code
class SectionHeader extends StatelessWidget {
  final String title;

  const SectionHeader({Key? key, required this.title}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.deepPurple,
          ),
        ),
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const InfoCard({
    Key? key,
    required this.icon,
    required this.label,
    required this.value,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.deepPurple, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DocumentCard extends StatelessWidget {
  final String name;
  final String status;
  final IconData icon;
  final Color color;
  final bool hasImage;
  final String subtitle;
  final VoidCallback onTap;

  const DocumentCard({
    Key? key,
    required this.name,
    required this.status,
    required this.icon,
    required this.color,
    required this.hasImage,
    required this.onTap,
    this.subtitle = '',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.deepPurple.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 16),
                  const SizedBox(width: 4),
                  Text(status),
                ],
              ),
              if (subtitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(subtitle, style: const TextStyle(fontSize: 12)),
                ),
              if (hasImage)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(Icons.photo, size: 14, color: Colors.blue.shade700),
                      const SizedBox(width: 4),
                      const Text('Document image available',
                          style: TextStyle(fontSize: 12, color: Colors.blue)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}

class SettingsItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final VoidCallback onTap;

  SettingsItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconColor,
    required this.onTap,
  });
}

class SettingsCard extends StatelessWidget {
  final List<SettingsItem> items;

  const SettingsCard({Key? key, required this.items}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;

          return Column(
            children: [
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: item.iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(item.icon, color: item.iconColor),
                ),
                title: Text(item.title),
                subtitle: Text(item.subtitle),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: item.onTap,
              ),
              if (index < items.length - 1)
                const Divider(height: 1, indent: 16, endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }
}
