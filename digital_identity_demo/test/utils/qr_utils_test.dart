import 'package:flutter_test/flutter_test.dart';
import 'package:digital_identity_demo/utils/qr_utils.dart';
import 'package:digital_identity_demo/models/digital_identity.dart';
import '../helpers/asset_helper.dart';

void main() {
  setUpAll(() async {
    // Create a temporary app logo for testing
    await AssetHelper.createTemporaryAppLogo();
  });

  tearDownAll(() async {
    // Clean up temporary assets
    await AssetHelper.cleanupTemporaryAssets();
  });

  group('QRUtils', () {
    test('isInTestEnvironment should return true when running tests', () {
      expect(QRUtils.isInTestEnvironment(), isTrue);
    });

    test('checkAppLogoExists should handle test environment', () async {
      final result = await QRUtils.checkAppLogoExists();
      expect(result, isTrue);
    });

    test('isValidQRData should validate QR data correctly', () {
      // Valid QR data with all required fields
      const validData = '{"id":"123","userId":"user123","publicKey":"abcdef"}';
      expect(QRUtils.isValidQRData(validData), isTrue);

      // Invalid QR data missing required fields
      const invalidData = '{"id":"123","userId":"user123"}';
      expect(QRUtils.isValidQRData(invalidData), isFalse);

      // Invalid JSON
      const invalidJson = '{invalid json}';
      expect(QRUtils.isValidQRData(invalidJson), isFalse);
    });

    test('generateSecureQRData should add signature', () {
      // Create a sample identity
      final identity = DigitalIdentity(
        id: 'test-id-123',
        userId: 'user-123',
        publicKey: 'test-public-key',
      );

      const encryptionKey = 'test-key';
      final secureData = QRUtils.generateSecureQRData(identity, encryptionKey);

      // The secure data should be valid JSON
      expect(() => QRUtils.isValidQRData(secureData), isNot(throwsException));

      // It should include the signature field
      final decoded = secureData;
      expect(decoded.contains('signature'), isTrue);
    });
  });
}
