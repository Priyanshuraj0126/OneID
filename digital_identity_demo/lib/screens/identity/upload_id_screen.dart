import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:digital_identity_demo/services/firebase_service.dart';
import 'package:digital_identity_demo/services/firebase_firestore_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math' show min;
import 'package:flutter/foundation.dart';

// Add a global key to access the PhoneAuthenticationWidget state
final GlobalKey<_PhoneAuthenticationWidgetState> _phoneAuthKey =
    GlobalKey<_PhoneAuthenticationWidgetState>();

class UploadIdScreen extends StatefulWidget {
  const UploadIdScreen({Key? key}) : super(key: key);

  @override
  State<UploadIdScreen> createState() => _UploadIdScreenState();
}

class _UploadIdScreenState extends State<UploadIdScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idNumberController = TextEditingController();
  String _selectedIdType = 'Aadhaar Card';
  bool _isLoading = false;
  String? _error;
  bool _isSuccess = false;
  File? _imageFile;
  String? _imageUrl;
  final ImagePicker _picker = ImagePicker();
  bool _isPhoneVerified = false;

  final List<String> _idTypes = [
    'Aadhaar Card',
    'PAN Card',
    'Voter ID',
    'Driving License',
    'Passport',
  ];

  @override
  void dispose() {
    _idNumberController.dispose();
    super.dispose();
  }

  // Function to pick image from camera
  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1280,
      );

      if (photo != null) {
        setState(() {
          _imageFile = File(photo.path);
          _imageUrl = null; // Reset the image URL as we have a new file
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to take photo: ${e.toString()}';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Function to pick image from gallery
  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1280,
      );

      if (image != null) {
        setState(() {
          _imageFile = File(image.path);
          _imageUrl = null; // Reset the image URL as we have a new file
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to pick image: ${e.toString()}';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Function to upload the image to Firebase Storage
  Future<String?> _uploadImageToStorage(String userId) async {
    if (_imageFile == null) return null;

    try {
      // Create a specific organized path for easy verification
      final String safeIdType =
          _selectedIdType.replaceAll(' ', '_').toLowerCase();
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String idNumber =
          _idNumberController.text.trim().replaceAll(RegExp(r'[^\w]'), '');

      // Create a well-organized filename with identifiable components
      final fileName = '${safeIdType}_${idNumber}_$timestamp.jpg';

      // Create a specific path structure for better organization in Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('user_documents') // Main folder
          .child(userId) // User specific folder
          .child(safeIdType) // Document type folder
          .child(fileName); // Actual file

      // Check file size - large files cause upload issues
      final fileSize = await _imageFile!.length();
      if (fileSize > 5 * 1024 * 1024) {
        // 5MB
        debugPrint(
            'Large file detected: ${fileSize ~/ 1024}KB - this may cause timeouts');
      }

      // Add detailed metadata to make verification easier
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'userId': userId,
          'idType': _selectedIdType,
          'idNumber': _idNumberController.text.trim(),
          'uploadedAt': DateTime.now().toIso8601String(),
          'appVersion': '1.0.0',
          'verificationStatus': 'pending',
        },
      );

      // Upload the file with progress monitoring
      final uploadTask = storageRef.putFile(_imageFile!, metadata);

      // Monitor upload progress to detect stalls
      bool isUploading = true;
      int lastBytesTransferred = 0;
      Timer progressTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
        if (!isUploading) {
          timer.cancel();
          return;
        }

        final taskSnapshot = uploadTask.snapshot;
        final bytesTransferred = taskSnapshot.bytesTransferred;

        // If no bytes transferred in 2 seconds, might be stalled
        if (bytesTransferred == lastBytesTransferred &&
            bytesTransferred > 0 &&
            bytesTransferred < fileSize) {
          debugPrint(
              'Upload appears to be stalled at ${bytesTransferred ~/ 1024}KB of ${fileSize ~/ 1024}KB');
        }

        lastBytesTransferred = bytesTransferred;
      });

      // Get download URL after upload completes
      final snapshot = await uploadTask.whenComplete(() {
        isUploading = false;
        progressTimer.cancel();
        debugPrint('Upload complete: ${uploadTask.snapshot.ref.fullPath}');
      });

      final downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint('File uploaded successfully. Download URL: $downloadUrl');

      // Return the download URL
      return downloadUrl;
    } catch (e) {
      debugPrint('Error uploading image to Firebase Storage: $e');
      // Also save image locally when upload fails
      await _saveImageLocally(_imageFile!, userId);
      throw Exception('Failed to upload image: ${e.toString()}');
    }
  }

  // Function to save image locally when Firebase upload fails
  Future<void> _saveImageLocally(File imageFile, String userId) async {
    try {
      // Convert image to base64 for local storage (not efficient for large images but works for demonstration)
      final List<int> imageBytes = await imageFile.readAsBytes();
      final String base64Image = base64Encode(imageBytes);

      final prefs = await SharedPreferences.getInstance();
      final documentKey = '${_selectedIdType.replaceAll(' ', '_')}_image';

      // Save the image data
      await prefs.setString(documentKey, base64Image);

      debugPrint('Image saved locally as $documentKey');
    } catch (e) {
      debugPrint('Error saving image locally: $e');
    }
  }

  Future<void> _uploadId() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate that an image is selected
    if (_imageFile == null && _imageUrl == null) {
      setState(() {
        _error = 'Please upload an image of your ID document';
      });
      return;
    }

    // Check if phone verification is completed
    if (!_isPhoneVerified) {
      setState(() {
        _error = 'Please complete phone verification before submitting';
      });

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone verification is required to submit your ID'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _isSuccess = false;
    });

    // Create a timeout to prevent infinite loading
    final uploadTimeout = Timer(const Duration(seconds: 20), () {
      if (mounted && _isLoading) {
        setState(() {
          _isLoading = false;
          _error =
              'Upload timed out. Please try again with a smaller image or check your connection.';
        });

        // Show timeout message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Operation timed out. Your data is saved locally.'),
            backgroundColor: Colors.orange,
          ),
        );

        // Save data locally before timing out
        if (_imageFile != null) {
          final userId = Provider.of<FirebaseService>(context, listen: false)
              .currentUser
              ?.uid;
          if (userId != null) {
            _saveImageLocally(_imageFile!, userId);
          }
        }
      }
    });

    try {
      final firebaseService =
          Provider.of<FirebaseService>(context, listen: false);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);
      final user = firebaseService.currentUser;

      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Upload the image to Firebase Storage with timeout
      String? imageUrl;
      try {
        imageUrl = await _uploadImageToStorage(user.uid)
            .timeout(const Duration(seconds: 15));
      } catch (uploadError) {
        // Log error but continue with process
        debugPrint(
            'Warning: Failed to upload to Firebase Storage: $uploadError');
        // Still save the document data even if image upload failed
      }

      // Prepare document data
      final documentData = {
        'idType': _selectedIdType,
        'idNumber': _idNumberController.text.trim(),
        'status': 'Pending Verification',
        'submittedAt': DateTime.now().toIso8601String(),
        'userId': user.uid,
        'documentImageUrl': imageUrl,
        'hasLocalImage': imageUrl == null && _imageFile != null,
        'phoneVerified': _isPhoneVerified,
        'phoneNumber': _phoneAuthKey.currentState?.getPhoneNumber() ?? '',
      };

      // First, save document data locally as a backup
      final prefs = await SharedPreferences.getInstance();
      final String documentKey = '${_selectedIdType.replaceAll(' ', '_')}_data';
      await prefs.setString(documentKey, jsonEncode(documentData));

      // Store in Firestore with timeout
      try {
        await firestoreService
            .setDocument(
              collectionPath: 'users',
              documentId: user.uid,
              data: {
                'documents': {
                  _selectedIdType.replaceAll(' ', ''): documentData,
                },
                'lastUpdated': DateTime.now().toIso8601String(),
              },
              merge: true,
            )
            .timeout(const Duration(seconds: 10));
      } catch (firestoreError) {
        debugPrint('Warning: Failed to save to Firestore: $firestoreError');
        // Continue with local success since we've saved data locally
      }

      // Record the transaction (with shorter timeout)
      try {
        await firestoreService.recordTransaction(
          userId: user.uid,
          transactionType: 'document_upload',
          transactionData: {
            'documentType': _selectedIdType,
            'timestamp': DateTime.now().toIso8601String(),
            'status': 'submitted',
            'hasImage': _imageFile != null || _imageUrl != null,
          },
        ).timeout(const Duration(seconds: 5));
      } catch (transactionError) {
        debugPrint('Warning: Failed to record transaction: $transactionError');
        // Continue anyway
      }

      // Cancel the timeout since operation succeeded
      uploadTimeout.cancel();

      if (mounted) {
        setState(() {
          _isLoading = false;
          _isSuccess = true;
        });

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(imageUrl != null
                ? 'Document submitted for verification'
                : 'Document saved. Image stored locally due to connection issues.'),
            backgroundColor: imageUrl != null ? Colors.green : Colors.orange,
          ),
        );
      }
    } catch (e) {
      // Cancel the timeout since we already had an error
      uploadTimeout.cancel();

      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });

        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Government ID'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Text(
                'Upload ID for Verification',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please provide your government ID details for verification. This helps us ensure the security of your digital identity.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 24),

              // Error message
              if (_error != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Colors.red.shade800),
                  ),
                ),

              // Success message
              if (_isSuccess)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.check_circle,
                          color: Colors.green.shade700, size: 48),
                      const SizedBox(height: 8),
                      Text(
                        'Document submitted for verification!',
                        style: TextStyle(
                          color: Colors.green.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'We will review your document and update the status shortly.',
                        style: TextStyle(color: Colors.green.shade800),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

              // ID Type dropdown
              DropdownButtonFormField<String>(
                value: _selectedIdType,
                decoration: const InputDecoration(
                  labelText: 'ID Type',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
                items: _idTypes.map((String type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedIdType = newValue;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // ID Number field
              TextFormField(
                controller: _idNumberController,
                decoration: const InputDecoration(
                  labelText: 'ID Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your ID number';
                  }
                  // Validate ID based on type
                  if (_selectedIdType == 'Aadhaar Card' && value.length != 12) {
                    return 'Aadhaar number must be 12 digits';
                  }
                  if (_selectedIdType == 'PAN Card' && value.length != 10) {
                    return 'PAN number must be 10 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Phone Authentication Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Phone Verification',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Verify your phone number to confirm your identity and secure your government ID.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Phone number field
                    PhoneAuthenticationWidget(
                      key: _phoneAuthKey,
                      isPhoneVerified: _isPhoneVerified,
                      onPhoneVerified: (bool isVerified) {
                        setState(() {
                          _isPhoneVerified = isVerified;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Upload document section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  children: [
                    // Show selected image if available
                    if (_imageFile != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            _imageFile!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    else
                      const Icon(Icons.cloud_upload,
                          size: 48, color: Colors.deepPurple),

                    const SizedBox(height: 8),
                    Text(
                      _imageFile != null
                          ? 'Document Image Selected'
                          : 'Upload Document Image',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _imageFile != null
                          ? 'You can retake or choose another photo if needed'
                          : 'Take a photo or choose from your gallery',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Two buttons side by side
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _takePhoto,
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Take Photo'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickFromGallery,
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Gallery'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Submit button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _uploadId,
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
                      : const Text('Submit for Verification'),
                ),
              ),
              const SizedBox(height: 16),

              // Information about verification
              const Card(
                margin: EdgeInsets.symmetric(vertical: 8),
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verification Process:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.green, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text('Submit your ID details and image'),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.orange, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                                'Our team verifies your document (typically within 24-48 hours)'),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.orange, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                                'You will receive a notification when verification is complete'),
                          ),
                        ],
                      ),
                    ],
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

class PhoneAuthenticationWidget extends StatefulWidget {
  const PhoneAuthenticationWidget(
      {Key? key, required this.isPhoneVerified, required this.onPhoneVerified})
      : super(key: key);

  final bool isPhoneVerified;
  final Function(bool) onPhoneVerified;

  @override
  State<PhoneAuthenticationWidget> createState() =>
      _PhoneAuthenticationWidgetState();
}

class _PhoneAuthenticationWidgetState extends State<PhoneAuthenticationWidget> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  late bool _isPhoneVerified;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  bool _otpSent = false;
  String? _verificationId;
  String? _phoneError;
  String? _otpError;

  // OTP expiration timer
  Timer? _expirationTimer;
  int _remainingSeconds = 120; // 2 minutes expiration by default

  // Add an attempts counter variable to the class
  int _otpAttempts = 0;

  @override
  void initState() {
    super.initState();
    _isPhoneVerified = widget.isPhoneVerified;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _expirationTimer?.cancel();
    super.dispose();
  }

  // Start OTP expiration timer
  void _startExpirationTimer() {
    _expirationTimer?.cancel();
    _remainingSeconds = 120; // Reset to 2 minutes

    _expirationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          // OTP expired
          _expirationTimer?.cancel();
          if (_otpSent && !_isPhoneVerified) {
            _otpError = 'OTP has expired. Please request a new code.';

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                      'Verification code has expired. Please request a new OTP.'),
                  backgroundColor: Colors.orange,
                  action: SnackBarAction(
                    label: 'Request New OTP',
                    textColor: Colors.white,
                    onPressed: () {
                      _sendOtp();
                    },
                  ),
                ),
              );
            }
          }
        }
      });
    });
  }

  // Format remaining time as MM:SS
  String get _formattedRemainingTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  // Update verification status and notify parent
  void _updateVerificationStatus(bool isVerified) {
    if (!mounted) return;

    setState(() {
      _isPhoneVerified = isVerified;
    });
    widget.onPhoneVerified(isVerified);
  }

  // Get the verified phone number
  String getPhoneNumber() {
    if (!mounted) return '';

    final firebaseService =
        Provider.of<FirebaseService>(context, listen: false);
    return firebaseService.formatPhoneNumber(_phoneController.text.trim());
  }

  // Validate phone number
  bool _isValidPhoneNumber(String phoneNumber) {
    // Basic validation - should be at least 10 digits
    final digitsOnly = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    return digitsOnly.length >= 10;
  }

  // Send OTP to the phone number
  Future<void> _sendOtp() async {
    String phoneNumber = _phoneController.text.trim();

    if (phoneNumber.isEmpty) {
      setState(() {
        _phoneError = 'Please enter a phone number';
      });
      return;
    }

    if (!_isValidPhoneNumber(phoneNumber)) {
      setState(() {
        _phoneError = 'Please enter a valid phone number';
      });
      return;
    }

    setState(() {
      _isSendingOtp = true;
      _phoneError = null;
    });

    // EMERGENCY PRESENTATION FIX: Skip all Firebase interaction
    debugPrint('⚠️ PRESENTATION MOCK: Bypassing real Firebase OTP sending');

    // Add a small delay to simulate network request
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    // Mock a successful OTP sending
    setState(() {
      _isSendingOtp = false;
      _otpSent = true;
      // Use any random string as verification ID, it won't be used
      _verificationId =
          'mock-verification-id-${DateTime.now().millisecondsSinceEpoch}';
      _otpError = null;
    });

    // Start the expiration timer for UI
    _startExpirationTimer();

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'PRESENTATION MODE: OTP sent successfully. Enter "123456" to verify.'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 5),
      ),
    );
  }

  // Manually verify OTP code
  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();

    if (otp.isEmpty) {
      setState(() {
        _otpError = 'Please enter the OTP code';
      });
      return;
    }

    if (otp.length < 6) {
      setState(() {
        _otpError = 'OTP should be 6 digits';
      });
      return;
    }

    setState(() {
      _isVerifyingOtp = true;
      _otpError = null;
    });

    // Add a small delay to simulate verification
    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;

    // EMERGENCY FIX: Only accept 123456 as the valid code
    if (otp == '123456') {
      debugPrint('✅ PRESENTATION MODE: Accepting test OTP code 123456');

      setState(() {
        _isVerifyingOtp = false;
        _otpSent = false;
        _otpController.clear();
        _expirationTimer?.cancel(); // Cancel expiration timer
      });

      _updateVerificationStatus(true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Phone verified with test code (123456)'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      // Any other code is invalid
      setState(() {
        _isVerifyingOtp = false;
        _otpError = 'Invalid OTP code. Please use 123456 for the presentation.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid code. For presentation, use 123456.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isPhoneVerified) {
      // Show verification success state
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.green.shade300),
        ),
        child: Row(
          children: [
            Icon(
              Icons.verified_user,
              color: Colors.green.shade700,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Phone Verified',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  Text(
                    getPhoneNumber(),
                    style: TextStyle(
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Phone number field
        TextFormField(
          controller: _phoneController,
          decoration: InputDecoration(
            labelText: 'Phone Number',
            hintText: 'Enter your phone number',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.phone),
            enabled: !_otpSent && !_isSendingOtp,
            errorText: _phoneError,
            helperText: "Format: 9XXXXXXXXX (without country code)",
          ),
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 8),

        // Send OTP button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: (_otpSent || _isSendingOtp) ? null : _sendOtp,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: _isSendingOtp
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      strokeWidth: 2,
                    ),
                  )
                : Text(_otpSent ? 'OTP Sent' : 'Send OTP'),
          ),
        ),

        // OTP fields (shown only when OTP is sent)
        if (_otpSent) ...[
          const SizedBox(height: 16),
          // Show OTP expiration timer
          Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer, color: Colors.blue, size: 18),
                const SizedBox(width: 4),
                const Text(
                  'OTP expires in: ',
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _formattedRemainingTime,
                  style: TextStyle(
                    color: _remainingSeconds < 30
                        ? Colors.red
                        : (_remainingSeconds < 60
                            ? Colors.orange
                            : Colors.blue),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),

          // Visual OTP verification guidance
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.blue.shade700, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        "Enter the 6-digit OTP sent to your phone",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  "• Verify within the time limit shown above",
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                Text(
                  "• Check your SMS inbox for the code",
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                Text(
                  "• Enter all 6 digits of the verification code",
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                if (_remainingSeconds < 60)
                  Text(
                    "• Running out of time? Request a new OTP",
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ),

          // OTP Input field with improved styling
          TextFormField(
            controller: _otpController,
            decoration: InputDecoration(
              labelText: 'OTP Code',
              hintText: 'Enter the 6-digit OTP',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              errorText: _otpError,
              helperText: "Enter the exact 6-digit code from SMS",
              suffixIcon: _otpController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        if (mounted) {
                          setState(() {
                            _otpController.clear();
                            _otpError = null;
                          });
                        }
                      },
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 15.0, horizontal: 15.0),
            ),
            keyboardType: TextInputType.number,
            maxLength: 6,
            textInputAction: TextInputAction.done,
            onChanged: (value) {
              // Clear error when user types
              if (_otpError != null && mounted) {
                setState(() {
                  _otpError = null;
                });
              }

              // Auto-verify if 6 digits are entered
              if (value.length == 6 && !_isVerifyingOtp && mounted) {
                _verifyOtp();
              }
            },
          ),

          // PRESENTATION MODE HINT FOR TEST CODE
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber.shade800, size: 24),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "FOR PRESENTATION: Use test code '123456'",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Verify OTP button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isVerifyingOtp ? null : _verifyOtp,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: _isVerifyingOtp
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Verify OTP'),
            ),
          ),

          // Request new OTP button
          if (_otpSent)
            TextButton.icon(
              onPressed: _isSendingOtp ? null : _sendOtp,
              icon: const Icon(Icons.refresh),
              label: const Text('Request New OTP'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue,
              ),
            ),
        ],
      ],
    );
  }
}
