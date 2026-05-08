import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Envia áudio ao bucket `evidences` (mesmo das evidências) e devolve URL pública.
Future<String> uploadCommentVoice(String filePath) async {
  final authId = Supabase.instance.client.auth.currentUser?.id;
  if (authId == null) {
    throw StateError('NO_SESSION');
  }

  final bytes = await File(filePath).readAsBytes();
  if (bytes.isEmpty) {
    throw StateError('EMPTY_AUDIO');
  }

  final lower = filePath.toLowerCase();
  final ext = lower.endsWith('.wav')
      ? 'wav'
      : lower.endsWith('.aac')
          ? 'aac'
          : 'm4a';
  final contentType = ext == 'wav'
      ? 'audio/wav'
      : ext == 'aac'
          ? 'audio/aac'
          : 'audio/mp4';

  final objectPath =
      'comment-voice/$authId/${DateTime.now().millisecondsSinceEpoch}.$ext';

  await Supabase.instance.client.storage.from('evidences').uploadBinary(
        objectPath,
        bytes,
        fileOptions: FileOptions(contentType: contentType, upsert: false),
      );

  return Supabase.instance.client.storage
      .from('evidences')
      .getPublicUrl(objectPath);
}
