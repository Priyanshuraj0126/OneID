import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:typed_data';

class DocumentViewScreen extends StatefulWidget {
  final Map<String, dynamic> document;

  const DocumentViewScreen({Key? key, required this.document})
      : super(key: key);

  @override
  State<DocumentViewScreen> createState() => _DocumentViewScreenState();
}

class _DocumentViewScreenState extends State<DocumentViewScreen> {
  bool _isLoading = true;
  bool _loadError = false;
  String? _imageUrl;
  Uint8List? _localImageBytes;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadDocumentImage();
  }

  Future<void> _loadDocumentImage() async {
    setState(() {
      _isLoading = true;
      _loadError = false;
    });

    try {
      // First try to load from URL if available
      final String? imageUrl = widget.document['documentImageUrl'] as String?;
      if (imageUrl != null && imageUrl.isNotEmpty) {
        setState(() {
          _imageUrl = imageUrl;
          _isLoading = false;
        });
        return;
      }

      // If no URL or it fails, try to load from local storage
      final bool hasLocalImage = widget.document['hasLocalImage'] == true;
      if (hasLocalImage) {
        await _loadLocalImage();
        return;
      }

      // If neither option works
      setState(() {
        _isLoading = false;
        _loadError = true;
        _errorMessage = 'No image found for this document';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _loadError = true;
        _errorMessage = 'Error loading image: $e';
      });
    }
  }

  Future<void> _loadLocalImage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String idType = widget.document['idType'] as String? ?? 'Unknown';
      final String documentKey = '${idType.replaceAll(' ', '_')}_image';

      final String? base64Image = prefs.getString(documentKey);
      if (base64Image == null || base64Image.isEmpty) {
        setState(() {
          _isLoading = false;
          _loadError = true;
          _errorMessage = 'Local image not found';
        });
        return;
      }

      // Convert base64 string to bytes
      final Uint8List imageBytes = base64Decode(base64Image);

      setState(() {
        _localImageBytes = imageBytes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _loadError = true;
        _errorMessage = 'Error loading local image: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String idType = widget.document['idType'] as String? ?? 'Unknown ID';
    final String status = widget.document['status'] as String? ?? 'Unknown';
    final String idNumber = widget.document['idNumber'] as String? ?? '';
    final String submittedAt = widget.document['submittedAt'] as String? ?? '';

    // Format date if available
    String formattedDate = 'Unknown date';
    if (submittedAt.isNotEmpty) {
      try {
        final DateTime date = DateTime.parse(submittedAt);
        formattedDate =
            '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}';
      } catch (e) {
        formattedDate = submittedAt;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(idType),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Document info
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Document Information',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInfoRow('Type', idType),
                    _buildInfoRow('ID Number', idNumber),
                    _buildInfoRow('Status', status),
                    _buildInfoRow('Submitted', formattedDate),
                  ],
                ),
              ),
            ),

            // Document image
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Document Image',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_isLoading)
                      const Center(
                        child: CircularProgressIndicator(),
                      )
                    else if (_loadError)
                      Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.broken_image,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _errorMessage,
                              style: const TextStyle(color: Colors.red),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else if (_imageUrl != null)
                      Container(
                        width: double.infinity,
                        height: 300,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            _imageUrl!,
                            fit: BoxFit.contain,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes !=
                                          null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.error,
                                      color: Colors.red, size: 48),
                                  const SizedBox(height: 8),
                                  Text('Error loading image: $error'),
                                ],
                              );
                            },
                          ),
                        ),
                      )
                    else if (_localImageBytes != null)
                      Container(
                        width: double.infinity,
                        height: 300,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            _localImageBytes!,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Verification status
            if (status == 'Pending Verification')
              Card(
                margin: const EdgeInsets.only(top: 16),
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.pending, color: Colors.orange.shade700),
                          const SizedBox(width: 8),
                          const Text(
                            'Pending Verification',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Your document has been submitted and is waiting for verification. This process typically takes 24-48 hours.',
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              )
            else if (status == 'Verified')
              Card(
                margin: const EdgeInsets.only(top: 16),
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.verified, color: Colors.green.shade700),
                          const SizedBox(width: 8),
                          const Text(
                            'Verified',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Your document has been verified successfully. You can now use this ID for verification purposes within the app.',
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              )
            else if (status == 'Rejected')
              Card(
                margin: const EdgeInsets.only(top: 16),
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.cancel, color: Colors.red.shade700),
                          const SizedBox(width: 8),
                          const Text(
                            'Verification Failed',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Your document verification failed. Please ensure the document is clear, valid, and matches the information provided. You can re-upload your document.',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(context, '/upload_id');
                          },
                          icon: const Icon(Icons.upload_file),
                          label: const Text('Upload Again'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade700,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
