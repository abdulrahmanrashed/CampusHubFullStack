import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/Chat/group_settings_page.dart';
import 'package:campushub/core/constants/giphy_constants.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/chat_audio_bubble.dart';
import 'package:campushub/core/widgets/chat_composer_bar.dart';
import 'package:campushub/core/widgets/shared_post_chat_card.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/chat_service.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/group_chat.dart';
import 'package:flutter/material.dart';
import 'package:giphy_picker/giphy_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;

class GroupChatRoomPage extends StatefulWidget {
  final String groupId;
  final String currentUserId;

  const GroupChatRoomPage({
    super.key,
    required this.groupId,
    required this.currentUserId,
  });

  @override
  State<GroupChatRoomPage> createState() => _GroupChatRoomPageState();
}

class _GroupChatRoomPageState extends State<GroupChatRoomPage> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isSending = false;
  bool _isUploadingMedia = false;

  @override
  void dispose() {
    _messageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _sendAudio(GroupChat group, File audioFile, int durationSeconds) async {
    if (!group.canSendMessage(widget.currentUserId)) return;

    setState(() => _isSending = true);
    try {
      await ChatService.sendGroupAudioMessage(
        groupId: widget.groupId,
        senderId: widget.currentUserId,
        audioFile: audioFile,
        durationSeconds: durationSeconds,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('StateError: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendMessage(GroupChat group) async {
    final text = _messageController.text;
    if (text.trim().isEmpty || _isSending || _isUploadingMedia) return;
    if (!group.canSendMessage(widget.currentUserId)) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      await ChatService.sendGroupMessage(
        groupId: widget.groupId,
        senderId: widget.currentUserId,
        text: text,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('StateError: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendMedia(GroupChat group, String mediaType) async {
    if (_isUploadingMedia || _isSending || !group.canSendMessage(widget.currentUserId)) {
      return;
    }

    final XFile? pickedFile = mediaType == MessageMediaType.image
        ? await _imagePicker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
          )
        : await _imagePicker.pickVideo(source: ImageSource.gallery);

    if (pickedFile == null || !mounted) return;

    setState(() => _isUploadingMedia = true);
    try {
      await ChatService.sendGroupMediaMessage(
        groupId: widget.groupId,
        senderId: widget.currentUserId,
        file: File(pickedFile.path),
        mediaType: mediaType,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('StateError: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingMedia = false);
    }
  }

  Future<void> _selectAndSendGiphy(GroupChat group) async {
    if (_isSending || _isUploadingMedia || !group.canSendMessage(widget.currentUserId)) {
      return;
    }

    final gif = await GiphyPicker.pickGif(
      context: context,
      apiKey: GiphyConstants.apiKey,
      fullScreenDialog: false,
      previewType: GiphyPreviewType.previewWebp,
      showPreviewPage: false,
    );

    if (gif == null || !mounted) return;
    final mediaUrl = gif.images.original?.url;
    if (mediaUrl == null || mediaUrl.isEmpty) return;

    setState(() => _isSending = true);
    try {
      await ChatService.sendGroupMessage(
        groupId: widget.groupId,
        senderId: widget.currentUserId,
        mediaUrl: mediaUrl,
        mediaType: MessageMediaType.gif,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('StateError: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _toggleFreeze(GroupChat group) async {
    try {
      await ChatService.toggleFreezeGroup(widget.groupId, !group.isFrozen);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            group.isFrozen ? 'تم إلغاء تجميد الشات' : 'تم تجميد الشات',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تحديث حالة التجميد')),
      );
    }
  }

  Future<void> _showMembersSheet(GroupChat group) async {
    final usersMap = await DatabaseService.fetchUsersByIds(group.members.toSet());

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusXl),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'أعضاء الجروب (${group.members.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Divider(height: 0),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: group.members.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 0, color: AppColors.divider),
                  itemBuilder: (context, index) {
                    final memberId = group.members[index];
                    final user = usersMap[memberId] ?? DatabaseService.placeholderUser(memberId);
                    final isAdmin = memberId == group.adminId;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: user.profilePicture.isEmpty
                            ? const AssetImage('image/profileim.png')
                                as ImageProvider
                            : CachedNetworkImageProvider(user.profilePicture),
                      ),
                      title: Text(user.name),
                      subtitle: isAdmin ? const Text('مسؤول') : null,
                      trailing: group.isAdmin(widget.currentUserId) &&
                              !isAdmin
                          ? TextButton(
                              onPressed: () async {
                                Navigator.pop(context);
                                try {
                                  await ChatService.banUserFromGroup(
                                    widget.groupId,
                                    memberId,
                                  );
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    const SnackBar(
                                      content: Text('تم حظر العضو من الجروب'),
                                    ),
                                  );
                                } catch (_) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    const SnackBar(
                                      content: Text('تعذر حظر العضو'),
                                    ),
                                  );
                                }
                              },
                              child: const Text(
                                'حظر',
                                style: TextStyle(color: AppColors.error),
                              ),
                            )
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminMenu(GroupChat group) {
    if (!group.isAdmin(widget.currentUserId)) return const SizedBox.shrink();

    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
      onSelected: (value) {
        switch (value) {
          case 'freeze':
            _toggleFreeze(group);
            break;
          case 'members':
            _showMembersSheet(group);
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'freeze',
          child: Text(group.isFrozen ? 'إلغاء تجميد الشات' : 'تجميد الشات'),
        ),
        const PopupMenuItem(
          value: 'members',
          child: Text('إدارة الأعضاء'),
        ),
      ],
    );
  }

  Widget _buildComposer(GroupChat group) {
    final canSend = group.canSendMessage(widget.currentUserId);

    return ChatComposerBar(
      messageController: _messageController,
      focusNode: _focusNode,
      isSending: _isSending,
      isUploadingMedia: _isUploadingMedia,
      enabled: canSend,
      onSendText: (text) async {
        _messageController.text = text;
        await _sendMessage(group);
      },
      onSendAudio: (file, duration) => _sendAudio(group, file, duration),
      onAttach: () => _showMediaPicker(group),
      onGif: () => _selectAndSendGiphy(group),
    );
  }

  void _showMediaPicker(GroupChat group) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.image_outlined, color: AppColors.primary),
                title: const Text('إرسال صورة'),
                onTap: () {
                  Navigator.pop(context);
                  _pickAndSendMedia(group, MessageMediaType.image);
                },
              ),
              ListTile(
                leading: const Icon(Icons.videocam_outlined, color: AppColors.primary),
                title: const Text('إرسال فيديو'),
                onTap: () {
                  Navigator.pop(context);
                  _pickAndSendMedia(group, MessageMediaType.video);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatMessageTime(DateTime dateTime) =>
      DateFormat.Hm().format(dateTime);

  void _openGroupSettings(GroupChat group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GroupSettingsPage(
          groupId: widget.groupId,
          currentUserId: widget.currentUserId,
        ),
      ),
    );
  }

  Widget _buildGroupAppBarTitle(GroupChat group) {
    return InkWell(
      onTap: () => _openGroupSettings(group),
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              backgroundImage: group.imageUrl.isNotEmpty
                  ? CachedNetworkImageProvider(group.imageUrl)
                  : null,
              child: group.imageUrl.isEmpty
                  ? Icon(
                      group.isStudyGroup
                          ? Icons.school_rounded
                          : Icons.groups_rounded,
                      size: 18,
                      color: AppColors.primary,
                    )
                  : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  if (group.isStudyGroup)
                    Text(
                      '${group.major ?? ''} • ${group.universityName ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<GroupChat?>(
      stream: ChatService.watchGroup(widget.groupId),
      builder: (context, groupSnapshot) {
        final group = groupSnapshot.data;
        if (groupSnapshot.connectionState == ConnectionState.waiting &&
            group == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (group == null) {
          return const Scaffold(
            body: Center(child: Text('الجروب غير موجود')),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            elevation: 0,
            title: _buildGroupAppBarTitle(group),
            actions: [_buildAdminMenu(group)],
          ),
          body: Column(
            children: [
              if (group.isFrozen)
                Container(
                  width: double.infinity,
                  color: AppColors.warning.withValues(alpha: 0.12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: const Text(
                    'الشات مجمّد — الأعضاء لا يمكنهم الإرسال',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.warning,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Expanded(
                child: StreamBuilder<List<ChatMessage>>(
                  stream: ChatService.watchGroupMessages(widget.groupId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final messages = snapshot.data ?? [];
                    if (messages.isEmpty) {
                      return const Center(
                        child: Text(
                          'لا توجد رسائل بعد. ابدأ المحادثة!',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      );
                    }

                    return _GroupMessagesList(
                      messages: messages,
                      group: group,
                      currentUserId: widget.currentUserId,
                      formatTime: _formatMessageTime,
                    );
                  },
                ),
              ),
              _buildComposer(group),
            ],
          ),
        );
      },
    );
  }
}

class _GroupMessagesList extends StatefulWidget {
  final List<ChatMessage> messages;
  final GroupChat group;
  final String currentUserId;
  final String Function(DateTime) formatTime;

  const _GroupMessagesList({
    required this.messages,
    required this.group,
    required this.currentUserId,
    required this.formatTime,
  });

  @override
  State<_GroupMessagesList> createState() => _GroupMessagesListState();
}

class _GroupMessagesListState extends State<_GroupMessagesList> {
  final Map<String, String> _senderNames = {};
  String? _loadedGroupId;

  @override
  void initState() {
    super.initState();
    _syncSenderNames();
  }

  @override
  void didUpdateWidget(covariant _GroupMessagesList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group.id != widget.group.id ||
        oldWidget.messages != widget.messages) {
      _syncSenderNames();
    }
  }

  Future<void> _syncSenderNames() async {
    if (_loadedGroupId != widget.group.id) {
      _loadedGroupId = widget.group.id;
      _senderNames.clear();
      final members =
          await DatabaseService.fetchUsersByIds(widget.group.members.toSet());
      if (!mounted || _loadedGroupId != widget.group.id) return;
      setState(() {
        for (final entry in members.entries) {
          _senderNames[entry.key] = _displayName(entry.value.name);
        }
      });
    }

    var updatedFromMessages = false;
    for (final message in widget.messages) {
      final storedName = message.senderName;
      if (storedName != null && storedName.isNotEmpty) {
        if (_senderNames[message.senderId] != storedName) {
          _senderNames[message.senderId] = storedName;
          updatedFromMessages = true;
        }
      }
    }
    if (updatedFromMessages && mounted) {
      setState(() {});
    }

    final missing = <String>{};
    for (final message in widget.messages) {
      final senderId = message.senderId;
      if (senderId.isEmpty || senderId == widget.currentUserId) continue;
      if (_senderNames.containsKey(senderId)) continue;
      missing.add(senderId);
    }

    if (missing.isEmpty) return;

    final users = await DatabaseService.fetchUsersByIds(missing);
    if (!mounted) return;

    setState(() {
      for (final entry in users.entries) {
        _senderNames[entry.key] = _displayName(entry.value.name);
      }
    });
  }

  static String _displayName(String name) =>
      name.trim().isEmpty ? 'عضو' : name.trim();

  String _nameForMessage(ChatMessage message) {
    if (message.senderName != null && message.senderName!.isNotEmpty) {
      return message.senderName!;
    }
    return _senderNames[message.senderId] ?? 'عضو';
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      itemCount: widget.messages.length,
      itemBuilder: (context, index) {
        final message = widget.messages[index];
        final isMine = message.senderId == widget.currentUserId;
        return _GroupMessageBubble(
          message: message,
          isMine: isMine,
          currentUserId: widget.currentUserId,
          senderName: isMine ? null : _nameForMessage(message),
          timeLabel: widget.formatTime(message.timestamp.toDate()),
        );
      },
    );
  }
}

class _GroupMessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;
  final String currentUserId;
  final String? senderName;
  final String timeLabel;

  const _GroupMessageBubble({
    required this.message,
    required this.isMine,
    required this.currentUserId,
    this.senderName,
    required this.timeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isGifOrSticker = message.isGifOrSticker;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Align(
        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!isMine && senderName != null)
                _IncomingSenderLabel(name: senderName!),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: isMine ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(isMine ? 16 : 4),
                    bottomRight: Radius.circular(isMine ? 4 : 16),
                  ),
                  border: isMine ? null : Border.all(color: AppColors.border),
                  boxShadow: isMine
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: message.isSharedContent
                        ? AppSpacing.sm
                        : AppSpacing.md,
                    vertical: AppSpacing.sm,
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
                      else if (message.isAudio)
                        ChatAudioBubble(message: message, isMine: isMine)
                      else if (message.hasMedia && message.isGifOrSticker)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CachedNetworkImage(
                            imageUrl: message.mediaUrl!,
                            width: message.isSticker ? 160 : 220,
                            height: message.isSticker ? 160 : 180,
                            fit: BoxFit.contain,
                          ),
                        )
                      else if (message.text.isNotEmpty &&
                          !message.isSharedContent)
                        Text(
                          message.text,
                          softWrap: true,
                          style: TextStyle(
                            color: isMine
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                      if (!message.isAudio) ...[
                        const SizedBox(height: 2),
                        Text(
                          timeLabel,
                          style: TextStyle(
                            fontSize: 10,
                            color: isMine
                                ? Colors.white.withValues(alpha: 0.75)
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IncomingSenderLabel extends StatelessWidget {
  final String name;

  const _IncomingSenderLabel({required this.name});

  @override
  Widget build(BuildContext context) {
    final isRtl = Bidi.detectRtlDirectionality(name);

    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.sm,
        right: AppSpacing.sm,
        bottom: 4,
      ),
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Align(
          alignment:
              isRtl ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary.withValues(alpha: 0.88),
              letterSpacing: 0.1,
            ),
          ),
        ),
      ),
    );
  }
}
