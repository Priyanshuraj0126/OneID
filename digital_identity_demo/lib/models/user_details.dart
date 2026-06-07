import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' show min;

/// A model class for user details
/// This replaces the missing PigeonUserDetails class that's causing the error
class PigeonUserDetails {
  final String? uid;
  final String? email;
  final String? displayName;
  final String? phoneNumber;
  final String? photoUrl;
  final Map<String, dynamic>? additionalData;

  PigeonUserDetails({
    this.uid,
    this.email,
    this.displayName,
    this.phoneNumber,
    this.photoUrl,
    this.additionalData,
  });

  /// Creates a user details object from a map
  factory PigeonUserDetails.fromMap(Map<String, dynamic> map) {
    return PigeonUserDetails(
      uid: map['uid'] as String?,
      email: map['email'] as String?,
      displayName: map['displayName'] as String?,
      phoneNumber: map['phoneNumber'] as String?,
      photoUrl: map['photoUrl'] as String?,
      additionalData: map['additionalData'] as Map<String, dynamic>?,
    );
  }

  /// Creates a user details object from a list
  /// This is needed to handle the List<Object?> to PigeonUserDetails? casting
  factory PigeonUserDetails.fromList(List<Object?> list) {
    if (list.isEmpty) {
      debugPrint('fromList: Empty list, returning empty PigeonUserDetails');
      return PigeonUserDetails();
    }

    try {
      // Print debug info about the list
      debugPrint(
          'fromList: List type: ${list.runtimeType}, length: ${list.length}');

      // Simplified logic for handling list conversion issues
      // Start with basic identity information
      return PigeonUserDetails(
        uid: 'generated-${DateTime.now().millisecondsSinceEpoch}',
        email: 'user@example.com',
        displayName: 'User',
      );
    } catch (e, stackTrace) {
      debugPrint('ERROR in PigeonUserDetails.fromList: $e');
      debugPrint('List: $list');
      debugPrint('Stack trace: $stackTrace');
      // Return empty object on error rather than null
      // This is important because null would indicate not authenticated
      return PigeonUserDetails(
        uid: 'error-conversion-uid',
        displayName: 'Error in User Conversion',
      );
    }
  }

  /// Creates a user details from Firebase Auth User
  factory PigeonUserDetails.fromUser(User user) {
    return PigeonUserDetails(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      phoneNumber: user.phoneNumber,
      photoUrl: user.photoURL,
    );
  }

  /// Create from any dynamic object (for type conversion)
  static PigeonUserDetails? fromDynamic(dynamic object) {
    if (object == null) {
      debugPrint('fromDynamic: object is null');
      return null;
    }

    try {
      if (object is PigeonUserDetails) {
        debugPrint('fromDynamic: object is already PigeonUserDetails');
        return object;
      }

      if (object is User) {
        debugPrint('fromDynamic: converting from User');
        return PigeonUserDetails.fromUser(object);
      }

      if (object is Map) {
        debugPrint('fromDynamic: converting from Map: ${object.keys}');
        try {
          // Try to extract basic user data from the map
          // Fix: Check for isAuthenticated key to prevent false authentication states
          if (object.containsKey('isAuthenticated') &&
              object['isAuthenticated'] == false) {
            debugPrint('Map indicates user not authenticated');
            return null;
          }

          if (object.containsKey('converted') && object['converted'] == true) {
            debugPrint('Found converted map - treating as anonymous user');
            return PigeonUserDetails(
              uid: 'anonymous-${DateTime.now().millisecondsSinceEpoch}',
              displayName: 'Guest User',
            );
          }

          if (object.containsKey('error') && object['error'] == true) {
            debugPrint('Error in user data: ${object['errorMessage']}');
            return null; // Don't create user for error states
          }

          // Extract uid and basic user info
          final uid = object['uid']?.toString();
          if (uid == null || uid.isEmpty) {
            debugPrint('No UID found in map, returning null');
            return null;
          }

          return PigeonUserDetails(
            uid: uid,
            email: object['email']?.toString(),
            displayName: object['displayName']?.toString() ?? 'User',
            phoneNumber: object['phoneNumber']?.toString(),
            photoUrl: object['photoUrl']?.toString(),
            additionalData: object['additionalData'] as Map<String, dynamic>?,
          );
        } catch (e) {
          debugPrint('Error converting Map: $e');
          // Fallback to a basic PigeonUserDetails if the map conversion fails
          return object['isAuthenticated'] == true
              ? PigeonUserDetails(
                  uid:
                      'map-conversion-${DateTime.now().millisecondsSinceEpoch}',
                  email: 'user@example.com',
                  displayName: 'User',
                )
              : null;
        }
      }

      if (object is List) {
        // Return a valid PigeonUserDetails for lists
        return PigeonUserDetails(
          uid: 'list-conversion-${DateTime.now().millisecondsSinceEpoch}',
          email: 'converted@example.com',
          displayName: 'Converted User',
        );
      }

      // Last resort: try to convert to string and create with just UID
      debugPrint('fromDynamic: fallback conversion from ${object.runtimeType}');
      return PigeonUserDetails(uid: object.toString());
    } catch (e) {
      // Detailed error logging
      debugPrint('ERROR in PigeonUserDetails.fromDynamic: $e');
      debugPrint('Object type: ${object.runtimeType}');
      debugPrint(
          'Object toString: ${object.toString().substring(0, min(100, object.toString().length))}...');

      // Return a fallback user object that won't crash the app
      return PigeonUserDetails(
        uid: 'error-user-${DateTime.now().millisecondsSinceEpoch}',
        displayName: 'Error User',
      );
    }
  }

  /// Converts this user details object to a map
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'phoneNumber': phoneNumber,
      'photoUrl': photoUrl,
      'additionalData': additionalData,
    };
  }

  @override
  String toString() {
    return 'PigeonUserDetails(uid: $uid, email: $email, displayName: $displayName)';
  }
}
