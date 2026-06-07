### Project: Digital Identity Manager (Demo Version)

This app is a demo prototype for a decentralized digital identity platform being developed in India. The goal is to allow users to:

- Sign up with basic info
- Perform a mock KYC process (e.g., entering Aadhaar or PAN)
- Generate a local DID (Decentralized Identifier) and keypair
- Receive a Verifiable Credential (VC) showing they are “KYC verified”
- Use their identity to log into third-party services via QR code

The entire flow is offline and self-contained:
- No backend or Firebase
- No actual KYC API
- All data is stored locally using `flutter_secure_storage` and/or `hive`
- All cryptographic operations (key generation, signing) happen on-device

Key Libraries to Use:
- `flutter_secure_storage`: for storing private keys
- `qr_flutter`: for generating QR codes
- `mobile_scanner`: for scanning QR codes
- `web3dart` or similar: for generating Ethereum-style keypairs and signing data

Structure:
- The app has 5 main screens: Sign Up, KYC, Dashboard, Show QR, Scan QR
- DID + VC are stored and reused across sessions
- No user authentication or server syncing required

This is a proof-of-concept and will be shown to academic guides for validation.
