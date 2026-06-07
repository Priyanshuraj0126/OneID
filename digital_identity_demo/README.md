# OneId App

A Flutter application for managing digital identities using blockchain technology.

## Setup Instructions

### Prerequisites
- Flutter SDK (version 3.0.0 or later)
- Android Studio or Visual Studio Code
- Firebase account

### Firebase Setup
1. Create a Firebase project at [Firebase Console](https://console.firebase.google.com/)
2. Register your app with Firebase:
   - For Android: Add an Android app with your package name and download `google-services.json`
   - For iOS: Add an iOS app with your bundle ID and download `GoogleService-Info.plist`
3. Place the configuration files in the appropriate locations:
   - Android: `android/app/google-services.json`
   - iOS: `ios/Runner/GoogleService-Info.plist`
4. Update the `.env` file with your Firebase configuration:
   ```
   FIREBASE_API_KEY=your_api_key
   FIREBASE_PROJECT_ID=your_project_id
   FIREBASE_MESSAGING_SENDER_ID=your_messaging_sender_id
   FIREBASE_APP_ID=your_app_id
   FIREBASE_MEASUREMENT_ID=your_measurement_id
   FIREBASE_IOS_CLIENT_ID=your_ios_client_id
   ```

### Environment Configuration
1. Create a copy of `.env.example` and rename it to `.env`
2. Fill in all required configuration values:
   - Firebase configuration (from Firebase Console)
   - Web3 configuration (if using blockchain features)
   - App configuration settings

### Installation
1. Clone the repository
2. Install dependencies:
   ```
   flutter pub get
   ```
3. Run the app:
   ```
   flutter run
   ```

## Features
- User authentication (email/password and Google Sign-In)
- Secure storage of credentials
- Digital identity management
- QR code generation and scanning
- Blockchain integration for verification

## Architecture
- Clean architecture approach
- Service-based dependency injection
- Environment-based configuration
- Secure storage for sensitive data

## Support
For issues or questions, please file an issue in the repository.

## License
This project is licensed under the MIT License - see the LICENSE file for details.
