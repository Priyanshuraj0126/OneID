import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  FirebaseAuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get user ID safely
  String get userId => _auth.currentUser?.uid ?? '';

  // Check if user is logged in
  bool get isLoggedIn => _auth.currentUser != null;

  // Sign up with email and password
  Future<UserCredential> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    String? phoneNumber,
  }) async {
    try {
      // Create user account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update display name
      await userCredential.user?.updateDisplayName(name);

      // Create user document in Firestore
      if (userCredential.user != null) {
        await _createUserDocument(
          userId: userCredential.user!.uid,
          email: email,
          name: name,
          phoneNumber: phoneNumber,
        );
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print('SignUp error: ${e.code} - ${e.message}');
      }
      throw _handleAuthException(e);
    } catch (e) {
      if (kDebugMode) {
        print('SignUp error: $e');
      }
      rethrow;
    }
  }

  // Sign in with email and password
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential;
    } catch (e) {
      debugPrint('Sign in error: $e');
      rethrow;
    }
  }

  // Sign in with Google
  Future<UserCredential> signInWithGoogle() async {
    try {
      // Trigger the Google Authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        throw Exception('Google sign in aborted by user');
      }

      // Obtain the auth details from the Google sign-in
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in with the credential
      final userCredential = await _auth.signInWithCredential(credential);

      // Check if this is a new user
      if (userCredential.additionalUserInfo?.isNewUser ?? false) {
        // Create user document in Firestore
        await _createUserDocument(
          userId: userCredential.user!.uid,
          email: userCredential.user!.email ?? '',
          name: userCredential.user!.displayName ?? 'User',
          photoUrl: userCredential.user!.photoURL,
        );
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print('Google SignIn error: ${e.code} - ${e.message}');
      }
      throw _handleAuthException(e);
    } catch (e) {
      if (kDebugMode) {
        print('Google SignIn error: $e');
      }
      rethrow;
    }
  }

  // Sign in with phone number
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(PhoneAuthCredential) verificationCompleted,
    required Function(FirebaseAuthException) verificationFailed,
    required Function(String, int?) codeSent,
    required Function(String) codeAutoRetrievalTimeout,
  }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: verificationCompleted,
        verificationFailed: (FirebaseAuthException e) {
          if (kDebugMode) {
            print('Phone verification failed: ${e.code} - ${e.message}');
          }
          verificationFailed(e);
        },
        codeSent: codeSent,
        codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Phone verification error: $e');
      }
      rethrow;
    }
  }

  // Confirm phone verification
  Future<UserCredential> confirmPhoneVerification({
    required String verificationId,
    required String smsCode,
    String? name,
  }) async {
    try {
      // Create credential
      final PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      // Sign in
      final userCredential = await _auth.signInWithCredential(credential);

      // Check if this is a new user
      if (userCredential.additionalUserInfo?.isNewUser ?? false) {
        // Create user document in Firestore
        await _createUserDocument(
          userId: userCredential.user!.uid,
          phoneNumber: userCredential.user!.phoneNumber,
          name: name ?? 'User',
        );
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print('Phone confirmation error: ${e.code} - ${e.message}');
      }
      throw _handleAuthException(e);
    } catch (e) {
      if (kDebugMode) {
        print('Phone confirmation error: $e');
      }
      rethrow;
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      debugPrint('Password reset error: $e');
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign out error: $e');
      rethrow;
    }
  }

  // Delete account
  Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('No user signed in');
      }
      await user.delete();
    } catch (e) {
      debugPrint('Delete account error: $e');
      rethrow;
    }
  }

  // Create user document in Firestore
  Future<void> _createUserDocument({
    required String userId,
    String? email,
    String? name,
    String? phoneNumber,
    String? photoUrl,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).set({
        'userId': userId,
        'email': email,
        'name': name,
        'phoneNumber': phoneNumber,
        'photoUrl': photoUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error creating user document: $e');
      }
      // We don't want to rethrow here as the auth might have succeeded
      // Instead, we'll handle this separately in the application
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    String? displayName,
    String? photoURL,
    String? phoneNumber,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        // Update auth profile
        if (displayName != null || photoURL != null) {
          await user.updateDisplayName(displayName);
          if (photoURL != null) {
            await user.updatePhotoURL(photoURL);
          }
        }

        // Update Firestore document
        final updateData = <String, dynamic>{
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (displayName != null) updateData['name'] = displayName;
        if (photoURL != null) updateData['photoUrl'] = photoURL;
        if (phoneNumber != null) updateData['phoneNumber'] = phoneNumber;

        if (additionalData != null) {
          updateData.addAll(additionalData);
        }

        await _firestore.collection('users').doc(user.uid).update(updateData);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Profile update error: $e');
      }
      rethrow;
    }
  }

  // Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user != null && user.email != null) {
        // Reauthenticate user
        final credential = EmailAuthProvider.credential(
          email: user.email!,
          password: currentPassword,
        );
        await user.reauthenticateWithCredential(credential);

        // Change password
        await user.updatePassword(newPassword);
      } else {
        throw Exception('User not logged in or has no email');
      }
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print('Password change error: ${e.code} - ${e.message}');
      }
      throw _handleAuthException(e);
    } catch (e) {
      if (kDebugMode) {
        print('Password change error: $e');
      }
      rethrow;
    }
  }

  // Helper method to handle FirebaseAuthExceptions
  Exception _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return Exception('This email is already registered. Please sign in.');
      case 'invalid-email':
        return Exception('The email address is not valid.');
      case 'user-disabled':
        return Exception(
            'This user has been disabled. Please contact support.');
      case 'user-not-found':
        return Exception('No user found with this email. Please sign up.');
      case 'wrong-password':
        return Exception('Incorrect password. Please try again.');
      case 'weak-password':
        return Exception(
            'The password is too weak. Please use a stronger password.');
      case 'operation-not-allowed':
        return Exception('This operation is not allowed.');
      case 'account-exists-with-different-credential':
        return Exception(
            'An account already exists with the same email but different sign-in credentials.');
      case 'invalid-credential':
        return Exception('The credential is invalid.');
      case 'invalid-verification-code':
        return Exception('The verification code is invalid.');
      case 'invalid-verification-id':
        return Exception('The verification ID is invalid.');
      case 'requires-recent-login':
        return Exception(
            'This operation requires recent authentication. Please sign in again.');
      default:
        return Exception(e.message ?? 'An unknown error occurred');
    }
  }

  // Create a new user with email and password
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential;
    } catch (e) {
      debugPrint('Create user error: $e');
      rethrow;
    }
  }

  // Verify email
  Future<void> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('No user signed in');
      }

      await user.sendEmailVerification();
    } catch (e) {
      debugPrint('Email verification error: $e');
      rethrow;
    }
  }

  // Check if email verification is pending
  bool isEmailVerificationPending() {
    final user = _auth.currentUser;
    return user != null && !user.emailVerified;
  }

  // Refresh the current user's data
  Future<void> refreshUserData() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await user.reload();
      }
    } catch (e) {
      debugPrint('Refresh user data error: $e');
      rethrow;
    }
  }

  // Get ID token
  Future<String?> getIdToken() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return null;
      }

      return await user.getIdToken();
    } catch (e) {
      debugPrint('Get ID token error: $e');
      rethrow;
    }
  }

  // Update email
  Future<void> updateEmail(String newEmail) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('No user signed in');
      }

      await user.updateEmail(newEmail);
    } catch (e) {
      debugPrint('Update email error: $e');
      rethrow;
    }
  }

  // Update password
  Future<void> updatePassword(String newPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('No user signed in');
      }

      await user.updatePassword(newPassword);
    } catch (e) {
      debugPrint('Update password error: $e');
      rethrow;
    }
  }
}
