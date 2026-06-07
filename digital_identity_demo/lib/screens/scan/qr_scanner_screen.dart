import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({Key? key}) : super(key: key);

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen>
    with WidgetsBindingObserver {
  late MobileScannerController _controller;
  bool _isScanning = true;
  bool _isCheckingPermission = true;
  bool _hasCameraPermission = false;
  String? _scannedData;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController();
    _checkCameraPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Handle app lifecycle changes
    if (state == AppLifecycleState.resumed) {
      _checkCameraPermission();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkCameraPermission() async {
    setState(() {
      _isCheckingPermission = true;
    });

    final status = await Permission.camera.status;
    if (status.isGranted) {
      setState(() {
        _hasCameraPermission = true;
        _isCheckingPermission = false;
      });
      return;
    }

    if (status.isDenied) {
      final result = await Permission.camera.request();
      setState(() {
        _hasCameraPermission = result.isGranted;
        _isCheckingPermission = false;
      });
      return;
    }

    // Permission is permanently denied
    setState(() {
      _hasCameraPermission = false;
      _isCheckingPermission = false;
    });
  }

  Future<void> _startScanner() async {
    if (!_hasCameraPermission) {
      await _checkCameraPermission();
      return;
    }

    setState(() {
      _isScanning = true;
      _scannedData = null;
      _error = null;
    });
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!_isScanning) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final firstBarcode = barcodes.first;
    final data = firstBarcode.rawValue;

    if (data == null || data.isEmpty) {
      setState(() {
        _error = 'Invalid QR code data';
      });
      return;
    }

    _processScannedData(data);
  }

  void _processScannedData(String data) {
    // Update scanning state and store data
    setState(() {
      _isScanning = false;
      _scannedData = data;
    });

    // Check if this is a OneID authentication URL
    if (data.contains('/oneid-scan-result') || data.contains('/mobile')) {
      _handleOneIdAuthentication(data);
      return;
    }

    // Check if the data is a valid JSON
    try {
      final jsonData = json.decode(data);

      // Process the JSON data
      if (jsonData is Map<String, dynamic> && jsonData.containsKey('id')) {
        _showVerificationDialog(jsonData);
      } else {
        // Show general QR code content
        _showScannedDataDialog(data);
      }
    } catch (e) {
      // Not a valid JSON, just show the scanned text
      _showScannedDataDialog(data);
    }
  }

  void _handleOneIdAuthentication(String url) async {
    try {
      // For demo purposes, proceed directly with authentication
      // without showing the confirmation dialog

      // Extract session ID from URL if present
      final Uri uri = Uri.parse(url);
      String sessionId = uri.queryParameters['session'] ?? '';

      if (sessionId.isNotEmpty) {
        // Direct authentication for demo - select a default DID
        const String did = 'did:oneid:priyanshu'; // Use Priyanshu's identity

        // Show a loading indicator
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Authenticating with OneID...'),
              duration: Duration(seconds: 1),
            ),
          );
        }

        // Extract server base URL
        final baseUrl = '${uri.scheme}://${uri.host}:${uri.port}';

        // Send authentication request directly
        try {
          // Direct authentication using the REST API
          final Uri authUri = Uri.parse('$baseUrl/api/authenticate-session');
          final Map<String, String> headers = {
            'Content-Type': 'application/json',
          };
          final Map<String, dynamic> body = {
            'sessionId': sessionId,
            'did': did,
          };

          // Make HTTP request
          final response = await http.post(
            authUri,
            headers: headers,
            body: json.encode(body),
          );

          if (response.statusCode == 200) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                      'Successfully authenticated! Auto-filling information...'),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 2),
                ),
              );
            }

            // Launch redirect URL so user can see the result
            final redirectUrl = '$baseUrl/dashboard.html';
            await launchUrl(
              Uri.parse(redirectUrl),
              mode: LaunchMode.externalApplication,
            );
          } else {
            throw 'Authentication failed: ${response.body}';
          }
        } catch (e) {
          // If direct authentication fails, fall back to regular flow
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        }
      } else {
        // If no session ID, just launch the URL
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      }

      // Show success message after launching
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('OneID authentication completed'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showScannedDataDialog(String data) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Scanned QR Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Content:'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                data,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isScanning = true;
                _scannedData = null;
              });
            },
            child: const Text('Scan Again'),
          ),
        ],
      ),
    );
  }

  void _showVerificationDialog(Map<String, dynamic> userData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Digital Identity Verified'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('User ID:'),
            const SizedBox(height: 4),
            Text(
              userData['id'] as String? ?? 'Unknown',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            if (userData.containsKey('name')) ...[
              const SizedBox(height: 12),
              const Text('Name:'),
              const SizedBox(height: 4),
              Text(
                userData['name'] as String? ?? 'Unknown',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            // Display other user details as needed
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isScanning = true;
                _scannedData = null;
              });
            },
            child: const Text('Scan Again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // When checking permission, show a loading indicator
    if (_isCheckingPermission) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // If no camera permission, show permission request screen
    if (!_hasCameraPermission) {
      return _buildPermissionRequest();
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: _isScanning ? _buildScannerView() : _buildResultView(),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionRequest() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.camera_alt,
              size: 80,
              color: Colors.grey,
            ),
            const SizedBox(height: 24),
            const Text(
              'Camera Access Required',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'We need camera access to scan QR codes. Please grant camera permission to continue.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                final result = await openAppSettings();
                if (result) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please grant camera access from settings, then return to the app',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Open Settings'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerView() {
    return Stack(
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: _onDetect,
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
          ),
          child: Stack(
            children: [
              Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white,
                      width: 2,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        'Scan OneId QR Code',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Position the QR code within the frame',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white70,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              // Add flash button
              Positioned(
                top: 40,
                right: 20,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: IconButton(
                    icon: ValueListenableBuilder(
                      valueListenable: _controller.torchState,
                      builder: (context, state, child) {
                        switch (state) {
                          case TorchState.off:
                            return const Icon(
                              Icons.flash_off,
                              color: Colors.white,
                            );
                          case TorchState.on:
                            return const Icon(
                              Icons.flash_on,
                              color: Colors.yellow,
                            );
                        }
                      },
                    ),
                    onPressed: () => _controller.toggleTorch(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 80,
          ),
          const SizedBox(height: 16),
          Text(
            'QR Code Detected',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _scannedData ?? 'Unknown data',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isScanning = true;
                _scannedData = null;
              });
            },
            child: const Text('Scan Again'),
          ),
        ],
      ),
    );
  }
}
