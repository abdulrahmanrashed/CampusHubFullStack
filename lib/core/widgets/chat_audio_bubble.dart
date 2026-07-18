import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:flutter/material.dart';

/// Ensures only one voice note plays at a time across the chat screen.
class ChatAudioPlaybackCoordinator {
  ChatAudioPlaybackCoordinator._();

  static AudioPlayer? _activePlayer;
  static String? _activeMessageId;

  static Future<void> registerPlayback({
    required AudioPlayer player,
    required String messageId,
  }) async {
    if (_activePlayer != null &&
        _activeMessageId != messageId &&
        _activePlayer != player) {
      await _activePlayer!.stop();
    }
    _activePlayer = player;
    _activeMessageId = messageId;
  }

  static Future<void> clearIfMatches(AudioPlayer player) async {
    if (_activePlayer == player) {
      _activePlayer = null;
      _activeMessageId = null;
    }
  }
}

class ChatAudioBubble extends StatefulWidget {
  final ChatMessage message;
  final bool isMine;

  const ChatAudioBubble({
    super.key,
    required this.message,
    required this.isMine,
  });

  @override
  State<ChatAudioBubble> createState() => _ChatAudioBubbleState();
}

class _ChatAudioBubbleState extends State<ChatAudioBubble> {
  late final AudioPlayer _player;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<PlayerState>? _stateSub;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _duration = Duration(seconds: widget.message.durationSeconds);
    _bindPlayerStreams();
  }

  void _bindPlayerStreams() {
    _positionSub = _player.onPositionChanged.listen((position) {
      if (!mounted) return;
      setState(() => _position = position);
    });
    _durationSub = _player.onDurationChanged.listen((duration) {
      if (!mounted || duration.inMilliseconds <= 0) return;
      setState(() => _duration = duration);
    });
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      final playing = state == PlayerState.playing;
      setState(() => _isPlaying = playing);
      if (state == PlayerState.completed) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
        unawaited(_player.seek(Duration.zero));
      }
    });
  }

  @override
  void dispose() {
    unawaited(ChatAudioPlaybackCoordinator.clearIfMatches(_player));
    unawaited(_positionSub?.cancel());
    unawaited(_durationSub?.cancel());
    unawaited(_stateSub?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _togglePlayback() async {
    final url = widget.message.playbackUrl;
    if (url == null || url.isEmpty) return;

    if (_isPlaying) {
      await _player.pause();
      return;
    }

    await ChatAudioPlaybackCoordinator.registerPlayback(
      player: _player,
      messageId: widget.message.id,
    );

    final state = _player.state;
    if (state == PlayerState.paused && _position.inMilliseconds > 0) {
      await _player.resume();
      return;
    }

    await _player.play(UrlSource(url));
  }

  String _formatDuration(Duration value) {
    final totalSeconds = value.inSeconds.clamp(0, 24 * 60 * 60);
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.isMine ? Colors.white : AppColors.primary;
    final muted = widget.isMine
        ? Colors.white.withValues(alpha: 0.75)
        : AppColors.textMuted;
    final totalMs = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds
        : widget.message.durationSeconds * 1000;
    final progress = totalMs > 0
        ? (_position.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : 0.0;

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 200),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: widget.isMine
                ? Colors.white.withValues(alpha: 0.18)
                : AppColors.primary.withValues(alpha: 0.1),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: _togglePlayback,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  _isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: accent,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: SliderComponentShape.noOverlay,
                      activeTrackColor: accent,
                      inactiveTrackColor: widget.isMine
                          ? Colors.white.withValues(alpha: 0.25)
                          : AppColors.border,
                      thumbColor: accent,
                    ),
                    child: Slider(
                      value: progress,
                      onChanged: totalMs <= 0
                          ? null
                          : (value) async {
                              final target = Duration(
                                milliseconds: (totalMs * value).round(),
                              );
                              await _player.seek(target);
                              if (mounted) setState(() => _position = target);
                            },
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      Icons.mic_rounded,
                      size: 14,
                      color: muted,
                    ),
                    Text(
                      _formatDuration(
                        _isPlaying || _position.inMilliseconds > 0
                            ? _position
                            : _duration,
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        ],
      ),
    );
  }
}
