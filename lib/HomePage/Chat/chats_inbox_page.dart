import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/Chat/chat_room_page.dart';
import 'package:campushub/HomePage/Chat/create_group_page.dart';
import 'package:campushub/HomePage/Chat/group_chat_room_page.dart';
import 'package:campushub/HomePage/Chat/search_study_groups_page.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/chat_service.dart';
import 'package:campushub/service/model/chat_room.dart';
import 'package:campushub/service/model/group_chat.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ChatsInboxPage extends StatefulWidget {
  final String currentUserId;

  const ChatsInboxPage({
    super.key,
    required this.currentUserId,
  });

  @override
  State<ChatsInboxPage> createState() => _ChatsInboxPageState();
}

class _ChatsInboxPageState extends State<ChatsInboxPage> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الرسائل'),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          if (_tabIndex == 1)
            IconButton(
              tooltip: 'البحث عن جروب دراسة',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SearchStudyGroupsPage(
                      currentUserId: widget.currentUserId,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.search_rounded),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                _InboxTabChip(
                  label: 'محادثات',
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                const SizedBox(width: AppSpacing.sm),
                _InboxTabChip(
                  label: 'جروبات',
                  selected: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _tabIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CreateGroupPage(
                      currentUserId: widget.currentUserId,
                    ),
                  ),
                );
              },
              backgroundColor: AppColors.primary,
              icon: const Icon(Icons.group_add_rounded, color: Colors.white),
              label: const Text(
                'إنشاء جروب',
                style: TextStyle(color: Colors.white),
              ),
            )
          : null,
      body: _tabIndex == 0 ? _DirectChatsTab(currentUserId: widget.currentUserId) : _GroupsTab(currentUserId: widget.currentUserId),
    );
  }
}

class _InboxTabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _InboxTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.1)
            : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DirectChatsTab extends StatelessWidget {
  final String currentUserId;

  const _DirectChatsTab({required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ChatRoom>>(
      stream: ChatService.watchUserChats(currentUserId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'تعذر تحميل المحادثات',
              style: TextStyle(color: AppColors.textMuted),
            ),
          );
        }

        final chats = snapshot.data ?? [];
        if (chats.isEmpty) {
          return _buildEmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'لا توجد محادثات بعد',
            subtitle: 'ابدأ محادثة من ملف شخصي لزميلك',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          itemCount: chats.length,
          separatorBuilder: (_, __) => const Divider(
            height: 1,
            indent: 76,
            color: AppColors.border,
          ),
          itemBuilder: (context, index) {
            return _ChatInboxTile(
              chat: chats[index],
              currentUserId: currentUserId,
            );
          },
        );
      },
    );
  }
}

class _GroupsTab extends StatelessWidget {
  final String currentUserId;

  const _GroupsTab({required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<GroupChat>>(
      stream: ChatService.watchUserGroups(currentUserId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final groups = snapshot.data ?? [];
        if (groups.isEmpty) {
          return _buildEmptyState(
            icon: Icons.groups_outlined,
            title: 'لا توجد جروبات بعد',
            subtitle: 'أنشئ مجموعة أصدقاء أو جروب دراسة',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          itemCount: groups.length,
          separatorBuilder: (_, __) => const Divider(
            height: 1,
            indent: 76,
            color: AppColors.border,
          ),
          itemBuilder: (context, index) {
            return _GroupInboxTile(
              group: groups[index],
              currentUserId: currentUserId,
            );
          },
        );
      },
    );
  }
}

Widget _buildEmptyState({
  required IconData icon,
  required String title,
  required String subtitle,
}) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 72,
            color: AppColors.textMuted.withValues(alpha: 0.35),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    ),
  );
}

class _ChatInboxTile extends StatelessWidget {
  final ChatRoom chat;
  final String currentUserId;

  const _ChatInboxTile({
    required this.chat,
    required this.currentUserId,
  });

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inHours < 24) return DateFormat.Hm().format(dateTime);
    if (diff.inDays < 7) return DateFormat.E().format(dateTime);
    return DateFormat.MMMd().format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    final otherUserId = chat.otherParticipantId(currentUserId);
    if (otherUserId.isEmpty) return const SizedBox.shrink();

    return FutureBuilder(
      future: usersRef.doc(otherUserId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final user = UserModel.fromDoc(snapshot.data!);
        final lastTime = chat.lastMessageTime.toDate();

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.surfaceVariant,
            backgroundImage: user.profilePicture.isEmpty
                ? const AssetImage('image/profileim.png') as ImageProvider
                : CachedNetworkImageProvider(user.profilePicture),
          ),
          title: Text(
            user.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            chat.lastMessage.isEmpty ? 'ابدأ المحادثة' : chat.lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
          ),
          trailing: Text(
            _formatTime(lastTime),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatRoomPage(
                  chatId: chat.id,
                  currentUserId: currentUserId,
                  otherUser: user,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _GroupInboxTile extends StatelessWidget {
  final GroupChat group;
  final String currentUserId;

  const _GroupInboxTile({
    required this.group,
    required this.currentUserId,
  });

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inHours < 24) return DateFormat.Hm().format(dateTime);
    if (diff.inDays < 7) return DateFormat.E().format(dateTime);
    return DateFormat.MMMd().format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    final lastTime = group.lastMessageTime.toDate();

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      leading: CircleAvatar(
        radius: 26,
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        backgroundImage: group.imageUrl.isNotEmpty
            ? CachedNetworkImageProvider(group.imageUrl)
            : null,
        child: group.imageUrl.isEmpty
            ? Icon(
                group.isStudyGroup
                    ? Icons.school_rounded
                    : Icons.group_rounded,
                color: AppColors.primary,
              )
            : null,
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (group.isFrozen)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(
                Icons.ac_unit_rounded,
                size: 14,
                color: AppColors.warning,
              ),
            ),
        ],
      ),
      subtitle: Text(
        group.lastMessage.isEmpty
            ? (group.isStudyGroup
                ? '${group.major ?? ''} • ${group.members.length} عضو'
                : '${group.members.length} عضو')
            : group.lastMessage,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 13,
        ),
      ),
      trailing: Text(
        _formatTime(lastTime),
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textMuted,
        ),
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GroupChatRoomPage(
              groupId: group.id,
              currentUserId: currentUserId,
            ),
          ),
        );
      },
    );
  }
}
