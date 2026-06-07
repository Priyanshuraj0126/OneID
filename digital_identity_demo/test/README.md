# Testing Guide for OneId

This directory contains tests for the OneId application.

## Running Tests

To run all tests:
```bash
flutter test
```

To run a specific test file:
```bash
flutter test test/utils/qr_utils_test.dart
```

To run tests with coverage:
```bash
flutter test --coverage
```

## Test Structure

- **widget_test.dart**: Basic widget testing (currently simplified)
- **utils/**: Tests for utility classes
- **helpers/**: Helper classes for testing
  - **asset_helper.dart**: Creates temporary assets for testing
  - **test_helpers.dart**: Provides mock implementations for services

## Test Utilities

### AssetHelper

The AssetHelper class provides utilities for creating temporary assets during tests:
- `createTemporaryAppLogo()`: Creates a placeholder app logo for testing
- `cleanupTemporaryAssets()`: Cleans up temporary assets after tests

### TestHelpers

This class provides mock implementations of services for testing purposes.

## Writing Tests

When writing new tests:

1. Use the `setUpAll` and `tearDownAll` methods to create and clean up test resources:
```dart
setUpAll(() async {
  await AssetHelper.createTemporaryAppLogo();
});

tearDownAll(() async {
  await AssetHelper.cleanupTemporaryAssets();
});
```

2. To test classes that depend on Firebase, you'll need to add proper mocking.

3. When testing QR code functionality, use the `isInTestEnvironment` method to detect when running in a test environment.

## Troubleshooting

If you encounter issues with asset loading during tests, make sure:
1. The AssetHelper is being used to create temporary assets
2. The assets directory structure matches what the app expects
3. The test is properly detecting the test environment using `QRUtils.isInTestEnvironment()` 