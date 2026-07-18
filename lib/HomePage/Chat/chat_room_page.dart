import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/core/constants/giphy_constants.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/chat_audio_bubble.dart';
import 'package:campushub/core/widgets/chat_composer_bar.dart';
import 'package:campushub/core/widgets/shared_post_chat_card.dart';
import 'package:campushub/service/chat_service.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:flutter/material.dart';
import 'package:giphy_picker/giphy_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';

class ChatRoomPage extends StatefulWidget {
  final String chatId;
  final String currentUserId;
  final UserModel otherUser;

  const ChatRoomPage({
    super.key,
    required this.chatId,
    required this.currentUserId,
    required this.otherUser,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isSending = false;
  bool _isUploadingMedia = false;
  bool _markAsReadScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markIncomingAsRead();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _markIncomingAsRead() async {
    await ChatService.markMessagesAsRead(
      chatId: widget.chatId,
      currentUserId: widget.currentUserId,
      otherUserId: widget.otherUser.id,
    );
  }

  void _scheduleMarkIncomingAsRead(List<ChatMessage> messages) {
    final hasUnread = messages.any(
      (message) =>
          message.senderId == widget.otherUser.id &&
          message.status != MessageStatus.read,
    );
    if (!hasUnread || _markAsReadScheduled) return;

    _markAsReadScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _markAsReadScheduled = false;
      await _markIncomingAsRead();
    });
  }

  Future<void> _sendAudio(File audioFile, int durationSeconds) async {
    setState(() => _isSending = true);
    try {
      await ChatService.sendAudioMessage(
        chatId: widget.chatId,
        senderId: widget.currentUserId,
        audioFile: audioFile,
        durationSeconds: durationSeconds,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال الرسالة الصوتية')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text;
    if (text.trim().isEmpty || _isSending || _isUploadingMedia) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      await ChatService.sendMessage(
        chatId: widget.chatId,
        senderId: widget.currentUserId,
        text: text,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال الرسالة')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendMedia(String mediaType) async {
    if (_isUploadingMedia || _isSending) return;

    final XFile? pickedFile = mediaType == MessageMediaType.image
        ? await _imagePicker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
          )
        : await _imagePicker.pickVideo(source: ImageSource.gallery);

    if (pickedFile == null || !mounted) return;

    setState(() => _isUploadingMedia = true);

    try {
      await ChatService.sendMediaMessage(
        chatId: widget.chatId,
        senderId: widget.currentUserId,
        file: File(pickedFile.path),
        mediaType: mediaType,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال الملف')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingMedia = false);
    }
  }

  void _showMediaPickerSheet() {
    if (_isUploadingMedia || _isSending) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.image_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('إرسال صورة'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndSendMedia(MessageMediaType.image);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.videocam_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('إرسال فيديو'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndSendMedia(MessageMediaType.video);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.gif_box_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('GIF / ملصق'),
                  onTap: () {
                    Navigator.pop(context);
                    _selectAndSendGiphy();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectAndSendGiphy() async {
    if (_isSending || _isUploadingMedia) return;

    final gif = await GiphyPicker.pickGif(
      context: context,
      apiKey: GiphyConstants.apiKey,
      fullScreenDialog: false,
      previewType: GiphyPreviewType.previewWebp,
      showPreviewPage: false,
    );

    if (gif == null || !mounted) return;

    final mediaUrl = gif.images.original?.url;
    if (mediaUrl == null || mediaUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر الحصول على رابط GIF')),
        );
      }
      return;
    }

    setState(() => _isSending = true);

    try {
      await ChatService.sendMessage(
        chatId: widget.chatId,
        senderId: widget.currentUserId,
        mediaUrl: mediaUrl,
        mediaType: MessageMediaType.gif,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال GIF')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  String _formatMessageTime(DateTime dateTime) {
    return DateFormat.Hm().format(dateTime);
  }

  Future<void> _handleMenuAction(String value) async {
    switch (value) {
      case 'mute':
        try {
          final nowMuted = await ChatService.toggleMuteChat(
            widget.chatId,
            widget.currentUserId,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                nowMuted ? 'تم كتم المحادثة' : 'تم إلغاء كتم المحادثة',
              ),
            ),
          );
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر تحديث إعدادات الكتم')),
          );
        }
        break;
      case 'block':
        try {
          await DatabaseService.addBlockedUser(
            currentUserId: widget.currentUserId,
            blockedUserId: widget.otherUser.id,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم حظر المستخدم')),
          );
          Navigator.pop(context);
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر حظر المستخدم')),
          );
        }
        break;
    }
  }

  Widget _buildAppBarActions() {
    return StreamBuilder<bool>(
      stream: ChatService.watchChatMuted(
        widget.chatId,
        widget.currentUserId,
      ),
      builder: (context, snapshot) {
        final isMuted = snapshot.data ?? false;

        return PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
          color: AppColors.surface,
          onSelected: _handleMenuAction,
          itemBuilder: (context) => [
            PopupMenuItem<String>(
              value: 'mute',
              child: Text(
                isMuted ? 'إلغاء الكتم' : 'كتم المحادثة',
                style: const TextStyle(color: AppColors.textPrimary),
              ),
            ),
            const PopupMenuItem<String>(
              value: 'block',
              child: Text(
                'حظر المستخدم',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.surfaceVariant,
              backgroundImage: widget.otherUser.profilePicture.isEmpty
                  ? const AssetImage('image/profileim.png') as ImageProvider
                  : CachedNetworkImageProvider(
                      widget.otherUser.profilePicture,
                    ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                widget.otherUser.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        actions: [_buildAppBarActions()],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: ChatService.watchMessages(widget.chatId),
              builder: (context, snapshot) {
                final isInitialLoad = snapshot.connectionState ==
                        ConnectionState.waiting &&
                    !snapshot.hasData;

                if (isInitialLoad) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  print('ChatRoom messages stream error: ${snapshot.error}');
                  return const Center(
                    child: Text(
                      'تعذر تحميل الرسائل',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  );
                }

                final messages = snapshot.data ?? [];
                if (messages.isNotEmpty) {
                  _scheduleMarkIncomingAsRead(messages);
                }

                if (messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'لا توجد رسائل بعد. قل مرحباً!',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMine = message.senderId == widget.currentUserId;
                    return _MessageBubble(
                      message: message,
                      isMine: isMine,
                      currentUserId: widget.currentUserId,
                      timeLabel: _formatMessageTime(
                        message.timestamp.toDate(),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return ChatComposerBar(
      messageController: _messageController,
      focusNode: _focusNode,
      isSending: _isSending,
      isUploadingMedia: _isUploadingMedia,
      onSendText: (text) async {
        _messageController.text = text;
        await _sendMessage();
      },
      onSendAudio: _sendAudio,
      onAttach: _showMediaPickerSheet,
      onGif: _selectAndSendGiphy,
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;
  final String currentUserId;
  final String timeLabel;

  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.currentUserId,
    required this.timeLabel,
  });

  void _openImagePreview(BuildContext context) {
    if (!message.hasMedia || !message.isImage) return;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        child: InteractiveViewer(
          child: CachedNetworkImage(
            imageUrl: message.mediaUrl!,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  void _openVideoPreview(BuildContext context) {
    if (!message.hasMedia || !message.isVideo) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _ChatVideoPreviewPage(
          videoUrl: message.mediaUrl!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isGifOrSticker = message.isGifOrSticker;
    final isShared = message.isSharedContent;
    final bubbleColor = (isGifOrSticker && !isShared)
        ? Colors.transparent
        : (isMine ? AppColors.primary : AppColors.surface);
    final hasMediaContent = message.isImage ||
        message.isVideo ||
        message.isGifOrSticker ||
        message.isAudio ||
        isShared;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Align(
        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.75,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMine ? 16 : 4),
                bottomRight: Radius.circular(isMine ? 4 : 16),
              ),
              border: isGifOrSticker
                  ? null
                  : (isMine ? null : Border.all(color: AppColors.border)),
              boxShadow: isGifOrSticker
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isGifOrSticker
                    ? 0
                    : (hasMediaContent ? AppSpacing.sm : AppSpacing.md),
                vertical: isGifOrSticker ? 0 : AppSpacing.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: isMine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
            if (message.isSharedContent)
              SharedContentChatCard(
                message: message,
                isMine: isMine,
                currentUserId: currentUserId,
              )
            else if (message.isImage && message.hasMedia)
              GestureDetector(
                onTap: () => _openImagePreview(context),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: message.mediaUrl!,
                    width: 220,
                    height: 220,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 220,
                      height: 220,
                      color: AppColors.surfaceVariant,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 220,
                      height: 220,
                      color: AppColors.surfaceVariant,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              )
            else if (message.isVideo && message.hasMedia)
              GestureDetector(
                onTap: () => _openVideoPreview(context),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 220,
                    height: 160,
                    color: Colors.black87,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.play_circle_fill_rounded,
                          size: 56,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                        Positioned(
                          bottom: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.videocam_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'فيديو',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (message.isGifOrSticker && message.hasMedia)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: message.mediaUrl!,
                  width: message.isSticker ? 160 : 220,
                  height: message.isSticker ? 160 : 180,
                  fit: BoxFit.contain,
                  httpHeaders: const {'accept': 'image/*'},
                  placeholder: (context, url) => SizedBox(
                    width: message.isSticker ? 160 : 220,
                    height: message.isSticker ? 160 : 180,
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  errorWidget: (context, url, error) => SizedBox(
                    width: message.isSticker ? 160 : 220,
                    height: message.isSticker ? 160 : 180,
                    child: const Icon(Icons.gif_box_outlined),
                  ),
                ),
              )
            else if (message.isAudio)
              ChatAudioBubble(message: message, isMine: isMine),
            if (message.text.isNotEmpty &&
                !message.isAudio &&
                !message.isSharedContent &&
                message.text != 'رسالة صوتية') ...[
              if (hasMediaContent) const SizedBox(height: AppSpacing.sm),
              Text(
                message.text,
                softWrap: true,
                style: TextStyle(
                  color: isMine ? Colors.white : AppColors.textPrimary,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: isGifOrSticker
                        ? AppColors.textMuted
                        : (isMine
                            ? Colors.white.withValues(alpha: 0.75)
                            : AppColors.textMuted),
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 4),
                  _MessageStatusIndicator(status: message.status),
                ],
              ],
            ),
          ],
        ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatVideoPreviewPage extends StatefulWidget {
  final String videoUrl;

  const _ChatVideoPreviewPage({required this.videoUrl});

  @override
  State<_ChatVideoPreviewPage> createState() => _ChatVideoPreviewPageState();
}

class _ChatVideoPreviewPageState extends State<_ChatVideoPreviewPage> {
  late VideoPlayerController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.play();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: _initialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const CircularProgressIndicator(color: Colors.white),
      ),
      floatingActionButton: _initialized
          ? FloatingActionButton(
              onPressed: () {
                setState(() {
                  _controller.value.isPlaying
                      ? _controller.pause()
                      : _controller.play();
                });
              },
              child: Icon(
                _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
              ),
            )
          : null,
    );
  }
}

class _MessageStatusIndicator extends StatelessWidget {
  final String status;

  const _MessageStatusIndicator({required this.status});

  Color get _color {
    switch (status) {
      case MessageStatus.read:
        return Colors.green;
      case MessageStatus.delivered:
        return Colors.orange;
      default:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: _color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 3),
        Icon(
          status == MessageStatus.sent ? Icons.check : Icons.done_all,
          size: 14,
          color: _color,
        ),
      ],
    );
  }
}
