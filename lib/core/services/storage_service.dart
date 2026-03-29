import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as path;

class StorageService {
  final SupabaseClient _supabase;

  StorageService(this._supabase);

  /// Upload a file to the specified bucket and get its public URL
  Future<String?> uploadFile({
    required File file,
    required String bucketName,
    required String prefix,
  }) async {
    try {
      final ext = path.extension(file.path);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}$ext';
      final filePath = '$prefix/$fileName';

      await _supabase.storage.from(bucketName).upload(
            filePath,
            file,
            fileOptions: const FileOptions(upsert: true),
          );

      // Get public URL
      final publicUrl =
          _supabase.storage.from(bucketName).getPublicUrl(filePath);

      return publicUrl;
    } catch (e) {
      debugPrint('Error uploading file: $e');
      return null;
    }
  }

  /// Upload multiple files
  Future<List<String>> uploadMultipleFiles({
    required List<File> files,
    required String bucketName,
    required String prefix,
  }) async {
    List<String> urls = [];
    for (var file in files) {
      final url = await uploadFile(
        file: file,
        bucketName: bucketName,
        prefix: prefix,
      );
      if (url != null) {
        urls.add(url);
      }
    }
    return urls;
  }
}
