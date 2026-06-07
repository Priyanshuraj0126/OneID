import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:digital_identity_demo/services/firebase_service.dart';
import 'package:digital_identity_demo/services/firebase_firestore_service.dart';
import 'package:digital_identity_demo/screens/auth/authentication_wrapper.dart';
import 'package:digital_identity_demo/screens/profile/profile_screen.dart';
import 'package:digital_identity_demo/screens/identity/upload_id_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:digital_identity_demo/services/connectivity_service.dart';
import 'dart:async';
import 'package:internet_connection_checker/internet_connection_checker.dart';

// This will ensure the ProfileScreen is completely separate
class ProfileRoute extends MaterialPageRoute {
  ProfileRoute()
      : super(
            builder: (context) => const ProfileScreen(),
            fullscreenDialog: true);
}

// ENABLE OFFLINE MODE FOR PRESENTATION
bool offlineMode = true;

// Services will be initialized in main()
late FirebaseService firebaseService;
late FirestoreService firestoreService;
final ConnectivityService connectivityService = ConnectivityService();

void main() async {
  // This must be called before any other Flutter code
  WidgetsFlutterBinding.ensureInitialized();

  bool hasInternet = false;
  try {
    // Check for actual internet connectivity
    hasInternet =
        await InternetConnectionChecker.createInstance().hasConnection;
    debugPrint(
        'Internet connectivity: ${hasInternet ? "AVAILABLE" : "NOT AVAILABLE"}');
  } catch (e) {
    debugPrint('Error checking internet: $e');
  }

  // Initialize services
  firebaseService = FirebaseService(offlineMode: offlineMode);
  firestoreService = FirestoreService(offlineMode: offlineMode);

  // Start the app
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provide services
        Provider<FirebaseService>.value(
          value: firebaseService,
        ),
        Provider<FirestoreService>.value(
          value: firestoreService,
        ),
        Provider<ConnectivityService>.value(
          value: connectivityService,
        ),
      ],
      child: MaterialApp(
        title: 'OneId',
        theme: ThemeData(
          primarySwatch: Colors.deepPurple,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const AuthenticationWrapper(),
          '/profile': (context) => const ProfileScreen(),
          '/upload_id': (context) => const UploadIdScreen(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
