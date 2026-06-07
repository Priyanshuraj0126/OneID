# Firebase Setup Guide for OneId

## Introduction
This guide will walk you through the process of setting up Firebase for the OneId application.

## Prerequisites

Before connecting Firebase to your Flutter application, ensure you have:

1. A Google account
2. Flutter SDK installed
3. Firebase CLI installed (`npm install -g firebase-tools`)
4. Flutter project created

## Step 1: Create a Firebase Account
If you don't already have a Firebase account, go to [firebase.google.com](https://firebase.google.com/) and sign up using your Google account.

## Step 2: Create a New Firebase Project
1. Go to the [Firebase Console](https://console.firebase.google.com/)
2. Click on "Add project"
3. Enter "OneId" as your project name
4. Enable/disable Google Analytics as preferred
5. Accept terms and click "Create project"
6. Wait for project creation to complete

## Step 3: Register Flutter App with Firebase

### Android Setup

1. In Firebase Console, click "Add app" and select Android
2. Enter package name from your `android/app/build.gradle` file (usually `com.example.digital_identity_demo`)
3. Enter app nickname (optional)
4. Enter SHA-1 key (for Google Sign-In)
   ```bash
   cd android && ./gradlew signingReport
   ```
5. Download `google-services.json`
6. Place `google-services.json` in `android/app/` directory
7. Modify `android/build.gradle`:
   ```gradle
   buildscript {
     dependencies {
       // Add this line
       classpath 'com.google.gms:google-services:4.3.15'
     }
   }
   ```
8. Modify `android/app/build.gradle`:
   ```gradle
   apply plugin: 'com.android.application'
   // Add this line
   apply plugin: 'com.google.gms.google-services'
   
   dependencies {
     // Add these lines
     implementation platform('com.google.firebase:firebase-bom:32.2.0')
     implementation 'com.google.firebase:firebase-analytics'
   }
   ```

### iOS Setup

1. In Firebase Console, click "Add app" and select iOS
2. Enter iOS bundle ID from your `ios/Runner.xcodeproj/project.pbxproj` file (usually `com.example.digitalIdentityDemo`)
3. Enter app nickname (optional)
4. Download `GoogleService-Info.plist`
5. Place `GoogleService-Info.plist` in `ios/Runner` directory using Xcode
6. Open Xcode, right-click the Runner directory, select "Add Files to 'Runner'"
7. Select the `GoogleService-Info.plist` file and add it
8. Ensure the file is included in the app target

## Step 4: Install Firebase Packages

Update your `pubspec.yaml` file to include Firebase dependencies:

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Firebase Core
  firebase_core: ^2.15.0
  
  # Firebase Authentication
  firebase_auth: ^4.7.2
  
  # Cloud Firestore
  cloud_firestore: ^4.8.4
  
  # Firebase Storage
  firebase_storage: ^11.2.5
  
  # Firebase Analytics
  firebase_analytics: ^10.4.4
  
  # Firebase Cloud Functions
  cloud_functions: ^4.3.4
  
  # Firebase Crashlytics (optional)
  firebase_crashlytics: ^3.3.4
```

Then run:

```bash
flutter pub get
```

## Step 5: Initialize Firebase in Flutter App

Create a file `lib/firebase_options.dart` using the FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=digital-identity-demo
```

Update your `main.dart` file:

```dart
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}
```

## Step 6: Setup Firestore Database

1. Go to Firebase Console > Build > Firestore Database
2. Click "Create database"
3. Start in production mode
4. Choose a database location closest to your users
5. Set up security rules for your database:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // User profiles - allow read for authenticated users, write only for own profile
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
      
      // Nested collections
      match /documents/{document=**} {
        allow read: if request.auth != null && request.auth.uid == userId;
        allow write: if request.auth != null && request.auth.uid == userId;
      }
    }
    
    // Identities - controlled access
    match /identities/{identityId} {
      allow read: if request.auth != null && 
                   (resource.data.userId == request.auth.uid || 
                    resource.data.isPublic == true);
      allow write: if request.auth != null && 
                    (resource.data.userId == request.auth.uid);
    }
    
    // Verifications - access controls
    match /verifications/{verificationId} {
      allow read: if request.auth != null &&
                   (resource.data.userId == request.auth.uid || 
                    resource.data.verifierId == request.auth.uid);
      allow create: if request.auth != null;
      allow update, delete: if request.auth != null && 
                             (resource.data.userId == request.auth.uid || 
                              resource.data.verifierId == request.auth.uid);
    }
  }
}
```

## Step 7: Setup Firebase Storage

1. Go to Firebase Console > Build > Storage
2. Click "Get started"
3. Start in production mode
4. Choose a location closest to your users
5. Set up security rules for your storage:

```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // User profiles and documents
    match /users/{userId}/{allPaths=**} {
      allow read: if request.auth != null && request.auth.uid == userId;
      allow write: if request.auth != null && request.auth.uid == userId 
                    && request.resource.size < 5 * 1024 * 1024 
                    && request.resource.contentType.matches('image/.*') 
                    || request.resource.contentType.matches('application/pdf');
    }
    
    // Verification documents
    match /verifications/{verificationId}/{allPaths=**} {
      allow read: if request.auth != null &&
                    (resource.metadata.userId == request.auth.uid ||
                     resource.metadata.verifierId == request.auth.uid);
      allow write: if request.auth != null && 
                    (resource.metadata.userId == request.auth.uid || 
                     resource.metadata.verifierId == request.auth.uid) &&
                    request.resource.size < 10 * 1024 * 1024;
    }
  }
}
```

## Step 8: Setup Firebase Authentication

1. Go to Firebase Console > Build > Authentication
2. Click "Get started"
3. Enable the authentication methods you need:
   - Email/Password
   - Google
   - Phone Number
4. Configure each provider according to requirements

## Step 9: Test Firebase Connection

Create a simple test to verify Firebase connection:

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: Text('Firebase Test')),
        body: Center(
          child: FutureBuilder(
            future: FirebaseFirestore.instance.collection('test').add({
              'message': 'Firebase Connected!',
              'timestamp': FieldValue.serverTimestamp(),
            }),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return CircularProgressIndicator();
              }
              if (snapshot.hasError) {
                return Text('Error: ${snapshot.error}');
              }
              return Text('Firebase successfully connected!');
            },
          ),
        ),
      ),
    );
  }
}
```

## Next Steps

After successfully connecting Firebase, you should:

1. Create service classes for Firebase interactions
2. Set up user authentication flows
3. Design and implement your Firestore data structure
4. Configure Storage for file uploads
5. Implement security rules for production

## Troubleshooting

1. **Dependencies Issues**
   - Ensure compatible versions in `pubspec.yaml`
   - Run `flutter clean` followed by `flutter pub get`

2. **Android Build Issues**
   - Check gradle version compatibility
   - Verify `google-services.json` is in the correct location

3. **iOS Build Issues**
   - Verify `GoogleService-Info.plist` is added to the correct target
   - Check iOS minimum deployment target in Xcode

4. **Firebase Initialization Failed**
   - Verify internet connection
   - Check Firebase project settings
   - Verify application ID matches registration 