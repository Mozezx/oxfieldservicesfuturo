import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseUpload {
  static Future<String> uploadFile({
    required String bucket,
    required String storagePath,
    required File file,
    required String contentType,
    bool upsert = false,
  }) async {
    await Supabase.instance.client.storage.from(bucket).upload(
          storagePath,
          file,
          fileOptions: FileOptions(contentType: contentType, upsert: upsert),
        );
    return Supabase.instance.client.storage.from(bucket).getPublicUrl(storagePath);
  }
}
