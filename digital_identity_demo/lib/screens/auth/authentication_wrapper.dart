import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:digital_identity_demo/services/firebase_service.dart';
import 'package:digital_identity_demo/screens/auth/auth_screen.dart';
import 'package:digital_identity_demo/screens/home/home_screen.dart';

/// A wrapper widget that listens to authentication state changes and
/// directs users to either the login screen or the home screen
class AuthenticationWrapper extends StatelessWidget {
  const AuthenticationWrapper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Access the FirebaseService
    final firebaseService =
        Provider.of<FirebaseService>(context, listen: false);

    // Check if user is authenticated (for offline mode)
    if (firebaseService.isOfflineMode) {
      return firebaseService.isAuthenticated
          ? const HomeScreen()
          : const AuthScreen();
    }

    // For online mode - listen to auth state changes
    return StreamBuilder(
      stream: firebaseService.authStateChanges,
      builder: (context, snapshot) {
        // If connected to auth and user is logged in
        if (snapshot.hasData) {
          return const HomeScreen();
        }

        // User is not logged in, show auth screen
        return const AuthScreen();
      },
    );
  }
}
