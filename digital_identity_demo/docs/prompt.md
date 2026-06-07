You are helping build a mobile application that enables users to create a decentralized digital identity, verify it using government-issued IDs (mocked), and use QR code-based login for third-party apps or websites. The app is built with Flutter and all data is stored locally for demo purposes—no backend, no Firebase.

Build clean, modular code that handles:
1. User onboarding and local identity creation (name, phone, etc.)
2. DID (Decentralized Identifier) generation using Ethereum-style key pairs
3. Mock KYC flow, issuing a Verifiable Credential (VC)
4. QR code display (for sign-in) and QR scan + sign (to authenticate)
5. Secure local storage of keys, user info, and credentials

Use Flutter best practices with appropriate packages (`flutter_secure_storage`, `qr_flutter`, `mobile_scanner`, etc.). Keep the code self-contained and easy to demo.
