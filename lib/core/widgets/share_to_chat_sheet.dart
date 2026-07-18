import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/widgets/user_avatar.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/chat_service.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/chat_room.dart';
import 'package:campushub/service/model/group_chat.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:flutter/material.dart';

/// Opens the in-app "Share to..." sheet for friends and groups.
Future<void> showShareToChatSheet({
  required BuildContext context,
  required String currentUserId,
  required ShareableContent content,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => ShareToChatSheet(
      currentUserId: currentUserId,
      content: content,
    ),
  );
}

class ShareToChatSheet extends StatefulWidget {
  final String currentUserId;
  final ShareableContent content;

  const ShareToChatSheet({
    super.key,
    required this.currentUserId,
    required this.content,
  });

  @override
  State<ShareToChatSheet> createState() => _ShareToChatSheetState();
}

class _ShareToChatSheetState extends State<ShareToChatSheet> {
  final _searchController = TextEditingController();
  String _query = '';
  final Set<String> _sentTargets = {};
  final Set<String> _sendingTargets = {};
  final Map<String, UserModel> _usersById = {};

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      final next = _searchController.text.trim().toLowerCase();
      if (next == _query) return;
      setState(() => _query = next);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<UserModel?> _userFor(String userId) async {
    if (userId.isEmpty) return null;
    if (_usersById.containsKey(userId)) return _usersById[userId];
    final snap = await usersRef.doc(userId).get();
    if (!snap.exists) return null;
    final user = UserModel.fromDoc(snap);
    _usersById[userId] = user;
    return user;
  }

  Future<void> _sendToChat(ChatRoom chat) async {
    final key = 'chat:${chat.id}';
    if (_sentTargets.contains(key) || _sendingTargets.contains(key)) return;

    setState(() => _sendingTargets.add(key));
    try {
      await ChatService.sendShareableToChat(
        chatId: chat.id,
        senderId: widget.currentUserId,
        content: widget.content,
      );
      if (!mounted) return;
      setState(() {
        _sendingTargets.remove(key);
        _sentTargets.add(key);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _sendingTargets.remove(key));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر الإرسال')),
      );
    }
  }

  Future<void> _sendToGroup(GroupChat group) async {
    final key = 'group:${group.id}';
    if (_sentTargets.contains(key) || _sendingTargets.contains(key)) return;

    setState(() => _sendingTargets.add(key));
    try {
      await ChatService.sendShareableToGroup(
        groupId: group.id,
        senderId: widget.currentUserId,
        content: widget.content,
      );
      if (!mounted) return;
      setState(() {
        _sendingTargets.remove(key);
        _sentTargets.add(key);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingTargets.remove(key));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('StateError: ', ''),
          ),
        ),
      );
    }
  }

  bool _match(String haystack) {
    if (_query.isEmpty) return true;
    return haystack.toLowerCase().contains(_query);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.78,
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'إرسال إلى...',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                widget.content.sheetSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'ابحث عن صديق أو جروب...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<ChatRoom>>(
                stream: ChatService.watchUserChats(widget.currentUserId),
                builder: (context, chatsSnap) {
                  return StreamBuilder<List<GroupChat>>(
                    stream: ChatService.watchUserGroups(widget.currentUserId),
                    builder: (context, groupsSnap) {
                      final chats = chatsSnap.data ?? const <ChatRoom>[];
                      final groups = groupsSnap.data ?? const <GroupChat>[];

                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          const _SectionLabel(title: 'الأصدقاء'),
                          if (chats.isEmpty)
                            const _EmptyHint(text: 'لا توجد محادثات بعد')
                          else
                            ...chats.map((chat) {
                              final otherId =
                                  chat.otherParticipantId(widget.currentUserId);
                              return FutureBuilder<UserModel?>(
                                future: _userFor(otherId),
                                builder: (context, userSnap) {
                                  final user = userSnap.data;
                                  final name = user?.name ?? 'صديق';
                                  if (!_match(name)) {
                                    return const SizedBox.shrink();
                                  }
                                  final key = 'chat:${chat.id}';
                                  return _ShareTargetTile(
                                    title: name,
                                    subtitle: 'محادثة مباشرة',
                                    leading: UserAvatar(
                                      imageUrl: user?.profilePicture ?? '',
                                      radius: 22,
                                    ),
                                    sent: _sentTargets.contains(key),
                                    sending: _sendingTargets.contains(key),
                                    onSend: () => _sendToChat(chat),
                                  );
                                },
                              );
                            }),
                          const SizedBox(height: 18),
                          const _SectionLabel(title: 'الجروبات'),
                          if (groups.isEmpty)
                            const _EmptyHint(text: 'لا توجد جروبات منضم لها')
                          else
                            ...groups.where((g) => _match(g.name)).map((group) {
                              final key = 'group:${group.id}';
                              return _ShareTargetTile(
                                title: group.name,
                                subtitle: group.isStudyGroup
                                    ? 'جروب دراسة'
                                    : 'جروب أصدقاء',
                                leading: CircleAvatar(
                                  radius: 22,
                                  backgroundColor: AppColors.primaryLight,
                                  backgroundImage: group.imageUrl.isNotEmpty
                                      ? CachedNetworkImageProvider(
                                          group.imageUrl,
                                        )
                                      : null,
                                  child: group.imageUrl.isEmpty
                                      ? const Icon(
                                          Icons.groups_rounded,
                                          color: AppColors.primary,
                                        )
                                      : null,
                                ),
                                sent: _sentTargets.contains(key),
                                sending: _sendingTargets.contains(key),
                                onSend: () => _sendToGroup(group),
                              );
                            }),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: Color(0xFF64748B),
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;

  const _EmptyHint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      ),
    );
  }
}

class _ShareTargetTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget leading;
  final bool sent;
  final bool sending;
  final VoidCallback onSend;

  const _ShareTargetTile({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.sent,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 36,
            child: sent
                ? TextButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.check_circle_rounded, size: 18),
                    label: const Text('تم الإرسال'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.success,
                      disabledForegroundColor: AppColors.success,
                    ),
                  )
                : FilledButton(
                    onPressed: sending ? null : onSend,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: sending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'إرسال',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
