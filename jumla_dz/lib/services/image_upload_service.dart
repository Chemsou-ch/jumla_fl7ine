import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as p;

class ImageUploadService {
  final ImagePicker _picker = ImagePicker();
  final SupabaseClient _supabase = Supabase.instance.client;

  // picks from gallery by default; imageQuality does the compression for us
  Future<File?> pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 70, // Built-in compression: 0-100
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (pickedFile != null) {
        return File(pickedFile.path);
      }
    } catch (e) {
      print('Error picking image: $e');
    }
    return null;
  }

  // uploads to a given bucket/folder and returns the public URL
  // deletes any existing file with the same prefix first (e.g. old avatar)
  Future<String?> _uploadImage(
    File file,
    String bucket,
    String folder,
    String filePrefix, {
    int maxRetries = 2,
  }) async {
    try {
      final ext = p.extension(file.path).toLowerCase();
      if (!['.jpg', '.jpeg', '.png', '.webp'].contains(ext)) {
        throw Exception('Invalid file type: $ext. Supported: jpg, png, webp.');
      }

      // 5MB limit
      final int sizeInBytes = await file.length();
      if (sizeInBytes > 5 * 1024 * 1024) {
        throw Exception('File too large: ${(sizeInBytes / (1024 * 1024)).toStringAsFixed(2)}MB. Max: 5MB.');
      }

      // remove any previous files with this prefix before uploading the new one
      try {
        final existingFiles = await _supabase.storage.from(bucket).list(path: folder);
        final filesToDelete = existingFiles
            .where((f) => f.name.startsWith(filePrefix))
            .map((f) => '$folder/${f.name}')
            .toList();
            
        if (filesToDelete.isNotEmpty) {
          await _supabase.storage.from(bucket).remove(filesToDelete);
        }
      } catch (e) {
        // first upload — no file to clean up, safe to ignore
        print('Cleanup note: $e');
      }

      final String fileName = '$filePrefix$ext';
      final String fullPath = '$folder/${fileName}';

      String? uploadedUrl;
      int attempts = 0;

      while (attempts <= maxRetries) {
        try {
          await _supabase.storage.from(bucket).upload(
                fullPath,
                file,
                fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
              );
          uploadedUrl = _supabase.storage.from(bucket).getPublicUrl(fullPath);
          break; // got it
        } catch (e) {
          attempts++;
          if (attempts > maxRetries) rethrow;
          await Future.delayed(Duration(seconds: attempts * 2)); // exponential backoff
        }
      }

      return uploadedUrl;
    } catch (e) {
      print('Error uploading image to $bucket: $e');
      rethrow; // let the UI handle it
    }
  }

  // profiles/{userId}/avatar.*
  Future<String?> uploadProfileImage(File file, String userId) async {
    return _uploadImage(file, 'profiles', userId, 'avatar');
  }

  // business/{userId}/logo.*
  Future<String?> uploadBusinessImage(File file, String userId) async {
    return _uploadImage(file, 'business', userId, 'logo');
  }

  // products/{userId}/{productId}.*
  // RLS policy requires the first folder component to be auth.uid()
  Future<String?> uploadProductImage(File file, String productId) async {
    // RLS policy: (storage.foldername(name))[1] = auth.uid()
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Cannot upload product image: No authenticated user.');
    }
    return _uploadImage(file, 'products', userId, productId);
  }

  // older overload — kept for compat
  Future<String?> uploadProductImageWithUser(File file, String userId, String productId) async {
    return _uploadImage(file, 'products', userId, productId);
  }
}
