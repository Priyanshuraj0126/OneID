import 'package:flutter/material.dart';

/// A utility class that provides standardized error messages for the application
class ErrorMessages {
  /// Private constructor to prevent instantiation
  ErrorMessages._();

  // Authentication errors
  static const String invalidEmail = 'Please enter a valid email address';
  static const String weakPassword =
      'Password must be at least 8 characters and include a number and special character';
  static const String emailAlreadyInUse =
      'An account already exists with this email';
  static const String userNotFound = 'No account found with this email';
  static const String wrongPassword = 'Incorrect password, please try again';
  static const String accountDisabled = 'This account has been disabled';
  static const String emailNotVerified =
      'Please verify your email before continuing';
  static const String tooManyRequests =
      'Too many failed attempts, please try again later';
  static const String networkError =
      'Network error, please check your connection';
  static const String unknownError =
      'An unknown error occurred, please try again';

  // Digital identity errors
  static const String identityCreationFailed =
      'Failed to create digital identity';
  static const String identityVerificationFailed =
      'Failed to verify digital identity';
  static const String identityNotFound = 'Digital identity not found';
  static const String blockchainError = 'Blockchain connection error';
  static const String privateKeyMissing = 'Private key not found';
  static const String qrCodeInvalid = 'Invalid QR code format';

  // Storage errors
  static const String storagePermissionDenied = 'Storage permission denied';
  static const String fileNotFound = 'File not found';
  static const String fileReadError = 'Could not read file';
  static const String fileWriteError = 'Could not write file';
  static const String secureStorageError = 'Secure storage error';

  // Firebase errors
  static const String firebaseInitError = 'Failed to initialize Firebase';
  static const String firestoreError = 'Database operation failed';
  static const String storageUploadError = 'Failed to upload file';
  static const String storageDownloadError = 'Failed to download file';

  // Validation errors
  static const String fieldRequired = 'This field is required';
  static const String invalidPhoneNumber = 'Please enter a valid phone number';
  static const String invalidDate = 'Please enter a valid date';
  static const String invalidName = 'Please enter a valid name';

  /// Get an error message from a Firebase exception code
  static String getFirebaseErrorMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return invalidEmail;
      case 'wrong-password':
        return wrongPassword;
      case 'user-not-found':
        return userNotFound;
      case 'user-disabled':
        return accountDisabled;
      case 'email-already-in-use':
        return emailAlreadyInUse;
      case 'weak-password':
        return weakPassword;
      case 'operation-not-allowed':
        return 'This operation is not allowed';
      case 'too-many-requests':
        return tooManyRequests;
      case 'network-request-failed':
        return networkError;
      default:
        return 'Error: $code';
    }
  }

  /// Display an error snackbar
  static void showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  /// Display a success snackbar
  static void showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  /// Format an exception into a user-friendly error message
  static String formatException(dynamic exception) {
    if (exception == null) return unknownError;

    // If the exception is a string, return it directly
    if (exception is String) return exception;

    // Check for specific exception types
    final message = exception.toString();

    if (message.contains('SocketException') ||
        message.contains('NetworkException')) {
      return networkError;
    }

    if (message.contains('Permission')) {
      return 'Permission denied';
    }

    if (message.contains('timeout') || message.contains('Timeout')) {
      return 'Request timed out, please try again';
    }

    // Return a shortened version of the error message
    if (message.length > 100) {
      return '${message.substring(0, 100)}...';
    }

    return message;
  }

  /// Validate an email address
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  /// Validate a password
  static bool isValidPassword(String password) {
    // At least 8 characters, with at least one number and one special character
    final passwordRegex = RegExp(
      r'^(?=.*[0-9])(?=.*[!@#$%^&*])[\w!@#$%^&*]{8,}$',
    );
    return passwordRegex.hasMatch(password);
  }

  /// Validate a phone number
  static bool isValidPhoneNumber(String phoneNumber) {
    // Simplified regex for international phone numbers
    final phoneRegex = RegExp(
      r'^\+?[0-9]{10,15}$',
    );
    return phoneRegex.hasMatch(phoneNumber);
  }
}
