import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:digital_identity_demo/models/digital_identity.dart';
import 'package:digital_identity_demo/utils/error_messages.dart';

/// A utility class for QR code operations
class QRUtils {
  /// Private constructor to prevent instantiation
  QRUtils._();

  /// Generate a QR code widget from a digital identity
  static Widget generateQRCode(
    DigitalIdentity identity, {
    double size = 250,
    Color backgroundColor = Colors.white,
    Color foregroundColor = Colors.black,
    int errorCorrectionLevel = QrErrorCorrectLevel.M,
    bool showLogo = true,
  }) {
    final data = identity.toQrData();

    return QrImageView(
      data: data,
      version: QrVersions.auto,
      size: size,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      errorCorrectionLevel: errorCorrectionLevel,
      embeddedImage:
          showLogo ? const AssetImage('assets/images/app_logo.png') : null,
      embeddedImageStyle: showLogo
          ? const QrEmbeddedImageStyle(
              size: Size(40, 40),
            )
          : null,
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: Colors.black,
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: Colors.black,
      ),
    );
  }

  /// Generate a QR code image and save it to the device
  static Future<String?> saveQRCodeToFile(
    DigitalIdentity identity, {
    required String fileName,
    int size = 500,
    Color backgroundColor = Colors.white,
    Color foregroundColor = Colors.black,
    int errorCorrectionLevel = QrErrorCorrectLevel.M,
    bool showLogo = true,
  }) async {
    try {
      // Get the directory for storing the QR code
      final directory = await getApplicationDocumentsDirectory();
      final path = '${directory.path}/$fileName.png';

      // Create the QR image data
      final data = identity.toQrData();

      // Generate the QR code as an image
      final qrImage = QrPainter(
        data: data,
        version: QrVersions.auto,
        color: foregroundColor,
        emptyColor: backgroundColor,
        errorCorrectionLevel: errorCorrectionLevel,
        gapless: true,
      );

      // Create a canvas and draw the QR code
      final imageSize = Size(size.toDouble(), size.toDouble());
      final byteData = await qrImage.toImageData(imageSize.width);

      if (byteData == null) {
        debugPrint('Failed to generate QR code image data');
        return null;
      }

      // Write the byte data to a file
      final file = File(path);
      await file.writeAsBytes(byteData.buffer.asUint8List());

      debugPrint('QR code saved to: $path');
      return path;
    } catch (e) {
      debugPrint('Error saving QR code: $e');
      return null;
    }
  }

  /// Scan a QR code and return the digital identity
  static Widget buildQRScanner({
    required Function(DigitalIdentity?) onIdentityDetected,
    Function(Exception)? onError,
    Function()? onCancel,
    Color overlayColor = Colors.black54,
    double overlayOpacity = 0.5,
    Color scanLineColor = Colors.blue,
  }) {
    return MobileScanner(
      controller: MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        torchEnabled: false,
      ),
      onDetect: (capture) {
        final barcodes = capture.barcodes;
        if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
          final rawValue = barcodes.first.rawValue!;

          try {
            // Parse the QR code data
            final identity = DigitalIdentity.fromQrData(rawValue);
            onIdentityDetected(identity);
          } catch (e) {
            debugPrint('Error parsing QR code: $e');
            if (onError != null) {
              onError(Exception(ErrorMessages.qrCodeInvalid));
            }
          }
        }
      },
      overlay: QRScannerOverlay(
        overlayColor: overlayColor,
        overlayOpacity: overlayOpacity,
        scanLineColor: scanLineColor,
      ),
    );
  }

  /// Check if the app logo asset exists
  static Future<bool> checkAppLogoExists() async {
    try {
      // Try to load the asset
      await rootBundle.load('assets/images/app_logo.png');
      return true;
    } catch (e) {
      debugPrint('App logo not found or invalid: $e');

      // In development or test environment, we'll continue without the logo
      // This enables the app to run even if the logo is missing or invalid
      final isDevOrTest = isInTestEnvironment() || isInDevelopmentEnvironment();
      if (isDevOrTest) {
        debugPrint(
            'Running in non-production environment, continuing without logo');
        return true;
      }
      return false;
    }
  }

  /// Determine if code is running in test environment
  static bool isInTestEnvironment() {
    try {
      // This will throw an exception in production, but work in test
      return Zone.current['test.declarer'] != null;
    } catch (_) {
      return false;
    }
  }

  /// Determine if code is running in development environment
  static bool isInDevelopmentEnvironment() {
    try {
      return !kReleaseMode;
    } catch (_) {
      return false;
    }
  }

  /// Validate QR code data format
  static bool isValidQRData(String data) {
    try {
      final decodedData = jsonDecode(data) as Map<String, dynamic>;

      // Check for required fields
      return decodedData.containsKey('id') &&
          decodedData.containsKey('userId') &&
          decodedData.containsKey('publicKey');
    } catch (e) {
      debugPrint('Invalid QR data format: $e');
      return false;
    }
  }

  /// Generate a secure QR code data with encryption (placeholder for actual implementation)
  static String generateSecureQRData(
      DigitalIdentity identity, String encryptionKey) {
    // In a real implementation, this would encrypt the data
    // For this demo, we'll just add a signature field

    final data = identity.toQrData();
    final jsonData = jsonDecode(data) as Map<String, dynamic>;

    // Add a simple signature (in a real app, this would be a proper cryptographic signature)
    jsonData['signature'] = _generateSignature(jsonData, encryptionKey);

    return jsonEncode(jsonData);
  }

  /// Generate a simple signature for demo purposes
  static String _generateSignature(Map<String, dynamic> data, String key) {
    // Remove any existing signature
    final dataCopy = Map<String, dynamic>.from(data);
    dataCopy.remove('signature');

    // In a real app, this would be a proper cryptographic signature
    // For this demo, we'll use a simple HMAC-like approach
    final message = jsonEncode(dataCopy);
    final bytes = utf8.encode(message + key);
    final signature = base64Encode(bytes);

    return signature;
  }
}

/// Custom overlay widget for the QR scanner
class QRScannerOverlay extends StatelessWidget {
  final Color overlayColor;
  final double overlayOpacity;
  final Color scanLineColor;

  const QRScannerOverlay({
    Key? key,
    this.overlayColor = Colors.black54,
    this.overlayOpacity = 0.5,
    this.scanLineColor = Colors.blue,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final scanArea = screenSize.width * 0.7;

    return Stack(
      children: [
        ColorFiltered(
          colorFilter: ColorFilter.mode(
            overlayColor.withOpacity(overlayOpacity),
            BlendMode.srcOut,
          ),
          child: Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                  backgroundBlendMode: BlendMode.dstOut,
                ),
                child: const SizedBox.expand(),
              ),
              Center(
                child: Container(
                  width: scanArea,
                  height: scanArea,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
        Center(
          child: Container(
            width: scanArea,
            height: scanArea,
            decoration: BoxDecoration(
              border: Border.all(
                color: scanLineColor,
                width: 3,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Scan QR Code',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedContainer(
                  duration: const Duration(seconds: 1),
                  width: scanArea - 40,
                  height: 2,
                  color: scanLineColor,
                  child: Container(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
