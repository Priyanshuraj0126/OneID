# App Logo Directory

Place your app logo files in this directory. The application expects at least the following files:

- `app_logo.png` - The main app logo displayed in QR codes and UI (recommended size 512x512px)

You may also want to include these variations:
- `app_logo_dark.png` - For use on dark backgrounds
- `app_logo_light.png` - For use on light backgrounds
- `app_logo_small.png` - For smaller UI elements (recommended size 64x64px)

These files should be PNG format with transparency.

## Implementation Details

The main app logo is used in the QRUtils class:

```dart
static Widget generateQRCode(DigitalIdentity identity, {
  // ...
}) {
  return QrImageView(
    // ...
    embeddedImage: const AssetImage('assets/images/app_logo.png'),
    embeddedImageStyle: const QrEmbeddedImageStyle(
      size: Size(40, 40),
    ),
    // ...
  );
}
```

## Google Sign-In Button

For Google sign-in, we're using the Material Icon `Icons.g_mobiledata` instead of an image asset:

```dart
OutlinedButton.icon(
  // ...
  icon: const Icon(Icons.g_mobiledata, size: 24),
  label: const Text('Sign In with Google'),
),
```

This approach avoids the need for a Google logo image file while maintaining a clean UI.

For more details, see `docs/app_logo_setup.md`. 