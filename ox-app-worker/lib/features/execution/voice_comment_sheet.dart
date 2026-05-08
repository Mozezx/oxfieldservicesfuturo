import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';

/// Bottom sheet: gravar áudio curto e devolver o caminho do arquivo local.
Future<String?> showVoiceCommentSheet(BuildContext context) async {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => const _VoiceCommentRecorder(),
  );
}

class _VoiceCommentRecorder extends StatefulWidget {
  const _VoiceCommentRecorder();

  @override
  State<_VoiceCommentRecorder> createState() => _VoiceCommentRecorderState();
}

class _VoiceCommentRecorderState extends State<_VoiceCommentRecorder> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  bool _busy = false;
  String? _filePath;
  Timer? _tick;
  Duration _elapsed = Duration.zero;

  @override
  void dispose() {
    _tick?.cancel();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  Future<void> _ensureMic() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted && mounted) {
      final t = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.voiceRecorderMicPermissionRequired),
        ),
      );
    }
  }

  Future<void> _toggleRecord() async {
    if (_busy) return;
    if (!_recording) {
      await _ensureMic();
      final granted = await Permission.microphone.isGranted;
      if (!granted) return;

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        if (mounted) {
          final t = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.voiceRecorderMicUnavailable)),
          );
        }
        return;
      }

      setState(() {
        _busy = true;
      });
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      _filePath = path;
      _elapsed = Duration.zero;
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _elapsed += const Duration(seconds: 1));
        }
      });
      setState(() {
        _recording = true;
        _busy = false;
      });
    } else {
      setState(() => _busy = true);
      _tick?.cancel();
      final outPath = await _recorder.stop();
      setState(() {
        _recording = false;
        _busy = false;
      });
      if (!mounted) return;
      Navigator.of(context).pop(outPath ?? _filePath);
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(LucideIcons.mic, color: AppColors.accent, size: 22),
                const SizedBox(width: 8),
                Text(
                  t.voiceRecorderTitle,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).pop<String>(null),
                  icon:
                      const Icon(LucideIcons.x, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t.voiceRecorderHint,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(
                _recording ? _fmt(_elapsed) : '00:00',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _toggleRecord,
              style: FilledButton.styleFrom(
                backgroundColor:
                    _recording ? AppColors.error : AppColors.accent,
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: Icon(_recording ? LucideIcons.square : LucideIcons.mic),
              label: Text(
                _recording
                    ? t.voiceRecorderStopAndSend
                    : t.voiceRecorderStartRecording,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed:
                  _busy ? null : () => Navigator.of(context).pop<String>(null),
              child: Text(
                t.commonCancel,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
