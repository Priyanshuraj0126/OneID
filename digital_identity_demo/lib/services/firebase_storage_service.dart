import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

class FirebaseStorageService {
  final FirebaseStorage _storage;

  FirebaseStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  // Get a reference to the storage root
  Reference get storageRef => _storage.ref();

  // Get a reference to user files
  Reference userFiles(String userId) => storageRef.child('users/$userId');

  // Get a reference to verification files
  Reference verificationFiles(String verificationId) =>
      storageRef.child('verifications/$verificationId');

  // Upload a file to Firebase Storage
  Future<String> uploadFile({
    required File file,
    required String userId,
    required String folder,
  }) async {
    try {
      final fileName = path.basename(file.path);
      final destination = 'users/$userId/$folder/$fileName';

      final ref = _storage.ref().child(destination);
      final uploadTask = ref.putFile(file);

      // Wait for the upload to complete
      final snapshot = await uploadTask.whenComplete(() {});

      // Get the download URL
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      debugPrint('Upload file error: $e');
      rethrow;
    }
  }

  // Upload raw data (e.g., from Web)
  Future<String> uploadData({
    required Uint8List data,
    required String userId,
    required String folder,
    required String fileName,
  }) async {
    try {
      final destination = 'users/$userId/$folder/$fileName';

      final ref = _storage.ref().child(destination);
      final uploadTask = ref.putData(data);

      // Wait for the upload to complete
      final snapshot = await uploadTask.whenComplete(() {});

      // Get the download URL
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      debugPrint('Upload data error: $e');
      rethrow;
    }
  }

  // Upload user profile picture
  Future<String> uploadProfilePicture({
    required File file,
    required String userId,
    Function(double)? onProgress,
  }) async {
    try {
      final extension = path.extension(file.path);
      final filePath = 'users/$userId/profile/profile_pic$extension';

      final metadata = {
        'userId': userId,
        'contentType': 'image',
        'uploadedAt': DateTime.now().toIso8601String(),
      };

      return await uploadFile(
        file: file,
        userId: userId,
        folder: 'profile',
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error uploading profile picture: $e');
      }
      rethrow;
    }
  }

  // Upload identity document
  Future<String> uploadIdentityDocument({
    required File file,
    required String userId,
    required String documentType,
    required String identityId,
    Function(double)? onProgress,
  }) async {
    try {
      final extension = path.extension(file.path);
      final fileName =
          '${documentType.toLowerCase().replaceAll(' ', '_')}$extension';
      final filePath = 'users/$userId/documents/$identityId/$fileName';

      final metadata = {
        'userId': userId,
        'identityId': identityId,
        'documentType': documentType,
        'uploadedAt': DateTime.now().toIso8601String(),
      };

      return await uploadFile(
        file: file,
        userId: userId,
        folder: 'documents/$identityId',
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error uploading identity document: $e');
      }
      rethrow;
    }
  }

  // Upload verification evidence
  Future<String> uploadVerificationEvidence({
    required File file,
    required String userId,
    required String verifierId,
    required String verificationId,
    Function(double)? onProgress,
  }) async {
    try {
      final extension = path.extension(file.path);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'evidence_$timestamp$extension';
      final filePath = 'verifications/$verificationId/evidence/$fileName';

      final metadata = {
        'userId': userId,
        'verifierId': verifierId,
        'verificationId': verificationId,
        'uploadedAt': DateTime.now().toIso8601String(),
      };

      return await uploadFile(
        file: file,
        userId: userId,
        folder: 'verifications/$verificationId/evidence',
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error uploading verification evidence: $e');
      }
      rethrow;
    }
  }

  // Download a file
  Future<File> downloadFile({
    required String storagePath,
    required String localPath,
    Function(double)? onProgress,
  }) async {
    try {
      final ref = _storage.ref(storagePath);
      final file = File(localPath);

      // Create download task
      final downloadTask = ref.writeToFile(file);

      // Listen to download progress if callback provided
      if (onProgress != null) {
        downloadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
          final progress = snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress(progress);
        });
      }

      // Wait for download to complete
      await downloadTask;

      return file;
    } catch (e) {
      if (kDebugMode) {
        print('Error downloading file: $e');
      }
      rethrow;
    }
  }

  // Get download URL for a file
  Future<String> getDownloadUrl(String storagePath) async {
    try {
      return await _storage.ref(storagePath).getDownloadURL();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting download URL: $e');
      }
      rethrow;
    }
  }

  // Delete a file from storage
  Future<void> deleteFile(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      await ref.delete();
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting file: $e');
      }
      rethrow;
    }
  }

  // List files in a directory
  Future<List<Reference>> listFilesInDirectory(String storagePath) async {
    try {
      final ref = _storage.ref(storagePath);
      final result = await ref.listAll();
      return result.items;
    } catch (e) {
      if (kDebugMode) {
        print('Error listing files: $e');
      }
      rethrow;
    }
  }

  // Get file metadata
  Future<FullMetadata> getFileMetadataByPath(String storagePath) async {
    try {
      final ref = _storage.ref(storagePath);
      return await ref.getMetadata();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting file metadata: $e');
      }
      rethrow;
    }
  }

  // Update file metadata
  Future<FullMetadata> updateFileMetadata({
    required String storagePath,
    required Map<String, String> metadata,
  }) async {
    try {
      final ref = _storage.ref(storagePath);
      return await ref.updateMetadata(
        SettableMetadata(customMetadata: metadata),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error updating file metadata: $e');
      }
      rethrow;
    }
  }

  // Get a list of all user documents
  Future<List<Map<String, dynamic>>> getUserDocuments(String userId) async {
    try {
      final userDocumentsPath = 'users/$userId/documents';
      final result = await listFilesInDirectory(userDocumentsPath);

      final documents = <Map<String, dynamic>>[];

      for (final item in result) {
        final metadata = await item.getMetadata();
        final downloadUrl = await item.getDownloadURL();

        documents.add({
          'name': item.name,
          'path': item.fullPath,
          'url': downloadUrl,
          'metadata': metadata.customMetadata ?? {},
          'size': metadata.size,
          'contentType': metadata.contentType,
          'createdTime': metadata.timeCreated,
          'updatedTime': metadata.updated,
        });
      }

      return documents;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting user documents: $e');
      }
      rethrow;
    }
  }

  // Delete all files in a directory
  Future<void> deleteDirectory(String storagePath) async {
    try {
      final ref = _storage.ref(storagePath);
      final result = await ref.listAll();

      // Delete all items
      for (final item in result.items) {
        await item.delete();
      }

      // Recursively delete all prefixes (subdirectories)
      for (final prefix in result.prefixes) {
        await deleteDirectory(prefix.fullPath);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting directory: $e');
      }
      rethrow;
    }
  }

  // Get metadata for a file by URL
  Future<Map<String, dynamic>> getFileMetadataByUrl(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      final metadata = await ref.getMetadata();

      return {
        'name': metadata.name,
        'path': metadata.fullPath,
        'size': metadata.size,
        'contentType': metadata.contentType,
        'createdAt': metadata.timeCreated?.millisecondsSinceEpoch,
        'updatedAt': metadata.updated?.millisecondsSinceEpoch,
        'md5Hash': metadata.md5Hash,
      };
    } catch (e) {
      debugPrint('Get metadata error: $e');
      rethrow;
    }
  }

  // Get a list of all files in a folder
  Future<List<String>> listFileUrls({
    required String userId,
    required String folder,
  }) async {
    try {
      final ListResult result =
          await _storage.ref('users/$userId/$folder').listAll();

      // Get the download URL for each item
      final urls = await Future.wait(
        result.items.map((ref) => ref.getDownloadURL()),
      );

      return urls;
    } catch (e) {
      debugPrint('List files error: $e');
      rethrow;
    }
  }

  // Copy a file from one location to another
  Future<String> copyFile({
    required String sourceUrl,
    required String userId,
    required String destFolder,
    required String destFileName,
  }) async {
    try {
      // Download the file data from the source URL
      final ref = _storage.refFromURL(sourceUrl);
      final bytes = await ref.getData();

      if (bytes == null) {
        throw Exception('Failed to download file data');
      }

      // Upload to the new location
      return await uploadData(
        data: bytes,
        userId: userId,
        folder: destFolder,
        fileName: destFileName,
      );
    } catch (e) {
      debugPrint('Copy file error: $e');
      rethrow;
    }
  }
}
