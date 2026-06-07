# App Logo Setup

To complete the app's visual identity, you need to place an app logo at the following location:

```
assets/images/app_logo.png
```

## App Logo Requirements

- **Format**: PNG with transparency
- **Size**: At least 512x512 pixels (will be displayed at different resolutions)
- **Style**: Flat design that works well on both light and dark backgrounds
- **Colors**: Use the app's primary colors

## Using the Logo in QR Codes

The app embeds your logo in the center of generated QR codes. This serves two purposes:

1. **Branding**: Makes the QR codes immediately recognizable as belonging to your app
2. **Trust**: Helps users verify that QR codes are legitimate

To change how the logo appears in QR codes, modify the `QRUtils` class:

```dart
// In lib/utils/qr_utils.dart
static Widget generateQRCode(...) {
  return QrImageView(
    ...
    embeddedImage: const AssetImage('assets/images/app_logo.png'),
    embeddedImageStyle: const QrEmbeddedImageStyle(
      size: Size(40, 40),
    ),
    ...
  );
}
```

## Alternative Logo Locations

If you need to use the logo in different contexts, consider creating variations:

- `app_logo_dark.png` - For use on dark backgrounds
- `app_logo_light.png` - For use on light backgrounds
- `app_logo_small.png` - For smaller UI elements

## Temporary Logo

For development purposes, you can use a placeholder logo until your final branding is ready. Search for "free placeholder logo" online and download a simple image, or create a basic shape with your app's initials. 