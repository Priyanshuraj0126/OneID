## Functional Requirements

### 1. User Onboarding
- Collect user name and phone number (no OTP)
- Save data locally using `SharedPreferences` or `hive`

### 2. KYC Flow (Mock)
- Input Aadhaar or PAN manually
- On submission, mark user as “KYC Verified”
- Generate a simple Verifiable Credential (VC) in JSON format
- Save VC locally

### 3. DID Creation
- Generate Ethereum-style keypair (using `web3dart`)
- Format a DID: `did:ethr:0x...`
- Save private key securely (`flutter_secure_storage`)
- Store public DID in local DB

### 4. Dashboard
- Show:
  - User details
  - KYC status
  - Public DID
  - “Show My QR” button
  - “Scan QR” button

### 5. QR Code Features
#### Show My QR
- Create QR from JSON:
  ```json
  {
    "did": "did:ethr:0x123...",
    "vc": "base64-encoded VC"
  }
