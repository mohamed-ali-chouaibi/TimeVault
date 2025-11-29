import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'supabase_service.dart';

class StorageService {
  static const String bucketName = 'capsule-media';

  /// Upload a single file to Supabase Storage
  /// Returns the file path (not URL, since bucket is private)
  static Future<String> uploadFile({
    required String userId,
    required String capsuleId,
    required XFile file,
    required String fileName,
  }) async {
    try {
      final bytes = await file.readAsBytes();
      final filePath = '$userId/$capsuleId/$fileName';

      debugPrint('📤 Uploading file: $filePath');

      await SupabaseService.client.storage
          .from(bucketName)
          .uploadBinary(filePath, bytes);

      debugPrint('✅ File uploaded: $filePath');
      // Return the file path, not URL (bucket is private)
      return filePath;
    } catch (e) {
      debugPrint('❌ Error uploading file: $e');
      rethrow;
    }
  }

  /// Upload multiple files and return their file paths
  static Future<List<String>> uploadMultipleFiles({
    required String userId,
    required String capsuleId,
    required List<XFile> files,
    required String fileType, // 'photo' or 'video'
  }) async {
    final List<String> filePaths = [];

    for (int i = 0; i < files.length; i++) {
      try {
        final extension = files[i].path.split('.').last;
        final fileName = '${fileType}_${i + 1}_${DateTime.now().millisecondsSinceEpoch}.$extension';

        final filePath = await uploadFile(
          userId: userId,
          capsuleId: capsuleId,
          file: files[i],
          fileName: fileName,
        );

        filePaths.add(filePath);
      } catch (e) {
        debugPrint('❌ Failed to upload ${fileType}_${i + 1}: $e');
        // Continue with other files even if one fails
      }
    }

    return filePaths;
  }

  /// Delete a file from storage
  static Future<void> deleteFile(String filePath) async {
    try {
      await SupabaseService.client.storage
          .from(bucketName)
          .remove([filePath]);
      debugPrint('🗑️ File deleted: $filePath');
    } catch (e) {
      debugPrint('❌ Error deleting file: $e');
      rethrow;
    }
  }

  /// Delete all files in a capsule folder
  static Future<void> deleteCapsuleFiles({
    required String userId,
    required String capsuleId,
  }) async {
    try {
      final folderPath = '$userId/$capsuleId';
      
      // List all files in the folder
      final files = await SupabaseService.client.storage
          .from(bucketName)
          .list(path: folderPath);

      if (files.isEmpty) {
        debugPrint('📁 No files to delete in $folderPath');
        return;
      }

      // Delete all files
      final filePaths = files.map((file) => '$folderPath/${file.name}').toList();
      await SupabaseService.client.storage
          .from(bucketName)
          .remove(filePaths);

      debugPrint('🗑️ Deleted ${files.length} files from $folderPath');
    } catch (e) {
      debugPrint('❌ Error deleting capsule files: $e');
      rethrow;
    }
  }

  /// Get signed URL for private file (valid for 1 hour)
  static Future<String> getSignedUrl(String filePath) async {
    try {
      final signedUrl = await SupabaseService.client.storage
          .from(bucketName)
          .createSignedUrl(filePath, 3600); // 1 hour expiry
      return signedUrl;
    } catch (e) {
      debugPrint('❌ Error getting signed URL: $e');
      rethrow;
    }
  }

  /// Get public URL (only works if bucket is public)
  static String getPublicUrl(String filePath) {
    return SupabaseService.client.storage
        .from(bucketName)
        .getPublicUrl(filePath);
  }
}
