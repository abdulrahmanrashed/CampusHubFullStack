import 'dart:async';
import 'dart:io';

import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

typedef AudioSendCallback = Future<void> Function(
  File audioFile,
  int durationSeconds,
);

class ChatComposerBar extends StatefulWidget {
  final TextEditingController messageController;
  final FocusNode focusNode;
  final bool isSending;
  final bool isUploadingMedia;
  final bool enabled;
  final Future<void> Function(String text) onSendText;
  final AudioSendCallback onSendAudio;
  final VoidCallback? onAttach;
  final VoidCallback? onGif;

  const ChatComposerBar({
    super.key,
    required this.messageController,
    required this.focusNode,
    required this.isSending,
    required this.isUploadingMedia,
    this.enabled = true,
    required this.onSendText,
    required this.onSendAudio,
    this.onAttach,
    this.onGif,
  });

  @override
  State<ChatComposerBar> createState() => _ChatComposerBarState();
}

class _ChatComposerBarState extends State<ChatComposerBar> {
  final AudioRecorder _recorder = AudioRecorder();
  Timer? _recordingTimer;
  bool _isRecording = false;
  bool _isSendingAudio = false;
  int _recordingSeconds = 0;
  String? _recordPath;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.messageController.text.trim().isNotEmpty;
    widget.messageController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.messageController.removeListener(_onTextChanged);
    _recordingTimer?.cancel();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  void _onTextChanged() {
    final next = widget.messageController.text.trim().isNotEmpty;
    if (next != _hasText && mounted) {
      setState(() => _hasText = next);
    }
  }

  String _formatTimer(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }

  Future<bool> _ensureMicPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<void> _startRecording() async {
    if (!widget.enabled || _isRecording || _isSendingAudio) return;

    final granted = await _ensureMicPermission();
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يلزم السماح باستخدام الميكروفون')),
      );
      return;
    }

    if (!await _recorder.hasPermission()) return;

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );

    if (!mounted) return;
    setState(() {
      _isRecording = true;
      _recordPath = path;
      _recordingSeconds = 0;
    });

    _recordingTimer?.cancel();
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordingSeconds++);
    });
  }

  Future<void> _cancelRecording() async {
    _recordingTimer?.cancel();
    if (await _recorder.isRecording()) {
      await _recorder.stop();
    }
    final path = _recordPath;
    if (path != null) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _recordingSeconds = 0;
      _recordPath = null;
    });
  }

  Future<void> _sendRecording() async {
    if (!_isRecording || _isSendingAudio) return;

    _recordingTimer?.cancel();
    final path = await _recorder.stop();
    final duration = _recordingSeconds;
    final filePath = path ?? _recordPath;

    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _recordingSeconds = 0;
      _recordPath = null;
    });

    if (filePath == null || duration < 1) {
      if (filePath != null) {
        final file = File(filePath);
        if (await file.exists()) await file.delete();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('التسجيل قصير جداً')),
        );
      }
      return;
    }

    setState(() => _isSendingAudio = true);
    try {
      await widget.onSendAudio(File(filePath), duration);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال الرسالة الصوتية')),
        );
      }
    } finally {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
      if (mounted) setState(() => _isSendingAudio = false);
    }
  }

  bool get _isBusy =>
      widget.isSending || widget.isUploadingMedia || _isSendingAudio;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            ),
            child: const Text(
              'تم تجميد الشات بواسطة المسؤول',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: _isRecording ? _buildRecordingBar() : _buildComposerRow(),
      ),
    );
  }

  Widget _buildRecordingBar() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          TextButton(
            onPressed: _cancelRecording,
            child: const Text(
              'إلغاء',
              style: TextStyle(color: AppColors.error),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  _formatTimer(_recordingSeconds),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: _isSendingAudio ? null : _sendRecording,
            style: FilledButton.styleFrom(
              minimumSize: const Size(72, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: _isSendingAudio
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('إرسال'),
          ),
        ],
      ),
    );
  }

  Widget _buildComposerRow() {
    return Row(
      children: [
        if (widget.onAttach != null)
          SizedBox(
            width: 40,
            height: 40,
            child: widget.isUploadingMedia
                ? const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    onPressed: _isBusy ? null : widget.onAttach,
                    icon: const Icon(
                      Icons.attach_file_rounded,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: 'إرفاق ملف',
                  ),
          ),
        if (widget.onGif != null)
          SizedBox(
            width: 40,
            height: 40,
            child: IconButton(
              onPressed: _isBusy ? null : widget.onGif,
              icon: const Icon(
                Icons.gif_box_outlined,
                color: AppColors.textPrimary,
              ),
              tooltip: 'GIF / ملصق',
            ),
          ),
        Expanded(
          child: TextField(
            controller: widget.messageController,
            focusNode: widget.focusNode,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) {
              if (_hasText && !_isBusy) {
                widget.onSendText(widget.messageController.text);
              }
            },
            decoration: InputDecoration(
              hintText: 'اكتب رسالة...',
              filled: true,
              fillColor: AppColors.surfaceVariant,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Material(
          color: AppColors.primary,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: _isBusy
                ? null
                : (_hasText
                    ? () => widget.onSendText(widget.messageController.text)
                    : _startRecording),
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 44,
              height: 44,
              child: _isBusy
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _hasText
                          ? Icons.send_rounded
                          : Icons.mic_none_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
