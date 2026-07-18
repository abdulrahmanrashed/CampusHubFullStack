import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/user_avatar.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/chat_service.dart';
import 'package:campushub/service/model/group_chat.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class GroupSettingsPage extends StatefulWidget {
  final String groupId;
  final String currentUserId;

  const GroupSettingsPage({
    super.key,
    required this.groupId,
    required this.currentUserId,
  });

  @override
  State<GroupSettingsPage> createState() => _GroupSettingsPageState();
}

class _GroupSettingsPageState extends State<GroupSettingsPage> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _uploadingImage = false;

  Future<void> _pickAndUploadGroupImage(GroupChat group) async {
    if (!group.isAdmin(widget.currentUserId) || _uploadingImage) return;

    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingImage = true);
    try {
      final imageUrl = await ChatService.uploadGroupImage(
        File(picked.path),
        widget.groupId,
      );
      await ChatService.updateGroupInfo(
        widget.groupId,
        newImageUrl: imageUrl,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث صورة الجروب')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر رفع صورة الجروب')),
      );
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Future<void> _showRenameDialog(GroupChat group) async {
    if (!group.isAdmin(widget.currentUserId)) return;

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => _RenameGroupDialog(initialName: group.name),
    );

    if (newName == null || newName.trim() == group.name.trim() || !mounted) {
      return;
    }

    try {
      await ChatService.updateGroupInfo(widget.groupId, newName: newName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث اسم الجروب')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تحديث اسم الجروب')),
      );
    }
  }

  Future<void> _showAddMembersSheet(GroupChat group) async {
    if (!group.isAdmin(widget.currentUserId)) return;

    final friends = await DatabaseService.getFollowingUsers(widget.currentUserId);
    final eligible = friends
        .where((user) => !group.members.contains(user.id))
        .toList();

    if (!mounted) return;

    if (eligible.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يوجد أصدقاء متاحون للإضافة')),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddMembersSheet(
        friends: eligible,
        onAdd: (selectedIds) async {
          Navigator.pop(context);
          try {
            await ChatService.addMembersToGroup(widget.groupId, selectedIds);
            if (!mounted) return;
            ScaffoldMessenger.of(this.context).showSnackBar(
              SnackBar(
                content: Text('تمت إضافة ${selectedIds.length} عضو'),
              ),
            );
          } catch (_) {
            if (!mounted) return;
            ScaffoldMessenger.of(this.context).showSnackBar(
              const SnackBar(content: Text('تعذر إضافة الأعضاء')),
            );
          }
        },
      ),
    );
  }

  Future<void> _confirmBanMember(GroupChat group, UserModel member) async {
    if (!group.isAdmin(widget.currentUserId) || member.id == group.adminId) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حظر العضو'),
        content: Text('هل تريد حظر ${member.name} من الجروب؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('حظر'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ChatService.banUserFromGroup(widget.groupId, member.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حظر العضو')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر حظر العضو')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<GroupChat?>(
      stream: ChatService.watchGroup(widget.groupId),
      builder: (context, snapshot) {
        final group = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting &&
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

        final isAdmin = group.isAdmin(widget.currentUserId);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('إعدادات الجروب'),
            centerTitle: true,
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            children: [
              _GroupProfileHeader(
                group: group,
                isAdmin: isAdmin,
                uploadingImage: _uploadingImage,
                onImageTap: () => _pickAndUploadGroupImage(group),
                onRenameTap: () => _showRenameDialog(group),
              ),
              const SizedBox(height: AppSpacing.lg),
              _InfoCard(group: group),
              if (isAdmin) ...[
                const SizedBox(height: AppSpacing.lg),
                _AdminActionTile(
                  icon: Icons.person_add_alt_1_rounded,
                  label: 'إضافة أعضاء جدد',
                  onTap: () => _showAddMembersSheet(group),
                ),
                const SizedBox(height: AppSpacing.sm),
                _AdminActionTile(
                  icon: group.isFrozen
                      ? Icons.ac_unit_rounded
                      : Icons.ac_unit_outlined,
                  label: group.isFrozen
                      ? 'إلغاء تجميد الشات'
                      : 'تجميد الشات',
                  subtitle: group.isFrozen
                      ? 'الأعضاء لا يمكنهم الإرسال حالياً'
                      : 'جعل الشات للقراءة فقط للأعضاء',
                  onTap: () async {
                    try {
                      await ChatService.toggleFreezeGroup(
                        widget.groupId,
                        !group.isFrozen,
                      );
                    } catch (_) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تعذر تحديث حالة التجميد'),
                        ),
                      );
                    }
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Text(
                'الأعضاء (${group.members.length})',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _MembersList(
                group: group,
                isAdmin: isAdmin,
                onBan: (member) => _confirmBanMember(group, member),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GroupProfileHeader extends StatelessWidget {
  final GroupChat group;
  final bool isAdmin;
  final bool uploadingImage;
  final VoidCallback onImageTap;
  final VoidCallback onRenameTap;

  const _GroupProfileHeader({
    required this.group,
    required this.isAdmin,
    required this.uploadingImage,
    required this.onImageTap,
    required this.onRenameTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: isAdmin ? onImageTap : null,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 52,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  backgroundImage: group.imageUrl.isNotEmpty
                      ? CachedNetworkImageProvider(group.imageUrl)
                      : null,
                  child: group.imageUrl.isEmpty
                      ? Icon(
                          group.isStudyGroup
                              ? Icons.school_rounded
                              : Icons.groups_rounded,
                          size: 44,
                          color: AppColors.primary,
                        )
                      : null,
                ),
                if (uploadingImage)
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  )
                else if (isAdmin)
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  group.name,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isAdmin) ...[
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onRenameTap,
                  icon: const Icon(
                    Icons.edit_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  tooltip: 'تعديل الاسم',
                ),
              ],
            ],
          ),
          if (group.isStudyGroup) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${group.major ?? ''} • ${group.universityName ?? ''}',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: group.isFriendsGroup
                  ? AppColors.secondary.withValues(alpha: 0.1)
                  : AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            ),
            child: Text(
              group.isFriendsGroup ? 'مجموعة أصدقاء • خاصة' : 'جروب دراسة • عام',
              style: textTheme.labelMedium?.copyWith(
                color: group.isFriendsGroup
                    ? AppColors.secondary
                    : AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final GroupChat group;

  const _InfoCard({required this.group});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.people_outline_rounded,
            label: 'عدد الأعضاء',
            value: '${group.members.length}',
          ),
          if (group.isFrozen) ...[
            const Divider(height: AppSpacing.lg),
            const _InfoRow(
              icon: Icons.ac_unit_rounded,
              label: 'حالة الشات',
              value: 'مجمّد',
              valueColor: AppColors.warning,
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.textMuted),
        const SizedBox(width: AppSpacing.sm),
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _AdminActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  const _AdminActionTile({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MembersList extends StatelessWidget {
  final GroupChat group;
  final bool isAdmin;
  final ValueChanged<UserModel> onBan;

  const _MembersList({
    required this.group,
    required this.isAdmin,
    required this.onBan,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, UserModel>>(
      future: DatabaseService.fetchUsersByIds(group.members.toSet()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final usersMap = snapshot.data ?? {};
        final memberIds = [...group.members];
        memberIds.sort((a, b) {
          if (a == group.adminId) return -1;
          if (b == group.adminId) return 1;
          final nameA = usersMap[a]?.name ?? '';
          final nameB = usersMap[b]?.name ?? '';
          return nameA.compareTo(nameB);
        });

        return Column(
          children: memberIds.map((memberId) {
            final user =
                usersMap[memberId] ?? DatabaseService.placeholderUser(memberId);
            final isGroupAdmin = memberId == group.adminId;

            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  UserAvatar(imageUrl: user.profilePicture, radius: 22),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (isGroupAdmin)
                          const Text(
                            'مسؤول',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (isAdmin && !isGroupAdmin)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'حظر العضو',
                      onPressed: () => onBan(user),
                      icon: const Icon(
                        Icons.person_remove_outlined,
                        size: 20,
                        color: AppColors.error,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _RenameGroupDialog extends StatefulWidget {
  final String initialName;

  const _RenameGroupDialog({required this.initialName});

  @override
  State<_RenameGroupDialog> createState() => _RenameGroupDialogState();
}

class _RenameGroupDialogState extends State<_RenameGroupDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تعديل اسم الجروب'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            hintText: 'اسم الجروب',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'الاسم مطلوب';
            }
            return null;
          },
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('حفظ'),
        ),
      ],
    );
  }

  void _save() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.pop(context, _controller.text.trim());
    }
  }
}

class _AddMembersSheet extends StatefulWidget {
  final List<UserModel> friends;
  final Future<void> Function(List<String> selectedIds) onAdd;

  const _AddMembersSheet({
    required this.friends,
    required this.onAdd,
  });

  @override
  State<_AddMembersSheet> createState() => _AddMembersSheetState();
}

class _AddMembersSheetState extends State<_AddMembersSheet> {
  final Set<String> _selectedIds = {};
  bool _adding = false;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.75;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      child: SafeArea(
        top: false,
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
                'إضافة أعضاء جدد',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            const Divider(height: 0),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: widget.friends.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final friend = widget.friends[index];
                  final selected = _selectedIds.contains(friend.id);

                  return Material(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _selectedIds.remove(friend.id);
                          } else {
                            _selectedIds.add(friend.id);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            UserAvatar(
                              imageUrl: friend.profilePicture,
                              radius: 20,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                friend.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Checkbox(
                              value: selected,
                              activeColor: AppColors.primary,
                              onChanged: (_) {
                                setState(() {
                                  if (selected) {
                                    _selectedIds.remove(friend.id);
                                  } else {
                                    _selectedIds.add(friend.id);
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: FilledButton(
                onPressed: _selectedIds.isEmpty || _adding
                    ? null
                    : () async {
                        setState(() => _adding = true);
                        await widget.onAdd(_selectedIds.toList());
                      },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  ),
                ),
                child: _adding
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text('إضافة (${_selectedIds.length})'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
