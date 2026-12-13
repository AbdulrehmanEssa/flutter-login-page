import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads image bytes to Firebase Storage and returns the public download URL
  Future<String> uploadImageBytes({
    required Uint8List bytes,
    required String filename,
    Function(double progress)? onProgress,
  }) async {
    try {
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String safeFilename = filename.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final Reference ref = _storage.ref().child('qr_generator_images/${timestamp}_$safeFilename');

      final SettableMetadata metadata = SettableMetadata(
        contentType: 'image/jpeg',
      );

      final UploadTask uploadTask = ref.putData(bytes, metadata);

      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        if (snapshot.totalBytes > 0 && onProgress != null) {
          final double progress = snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress(progress);
        }
      });

      final TaskSnapshot completedSnapshot = await uploadTask;
      final String downloadUrl = await completedSnapshot.ref.getDownloadURL();
      return downloadUrl;
    } on FirebaseException catch (e) {
      if (e.code == 'unauthorized' || e.code == 'permission-denied') {
        throw Exception(
            'Firebase Storage Permission Denied. Please ensure Firebase Storage Security Rules are configured in Firebase Console.');
      } else if (e.code == 'object-not-found' || e.code == 'bucket-not-found') {
        throw Exception(
            'Firebase Storage Bucket Not Found. Please enable Firebase Storage in Firebase Console.');
      }
      throw Exception('Firebase Storage Error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }
}
