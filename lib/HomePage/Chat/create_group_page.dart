import 'package:campushub/HomePage/Chat/group_chat_room_page.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/user_avatar.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/chat_service.dart';
import 'package:campushub/service/model/group_chat.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:flutter/material.dart';

enum _CreateGroupMode { friends, study }

class CreateGroupPage extends StatefulWidget {
  final String currentUserId;

  const CreateGroupPage({super.key, required this.currentUserId});

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  _CreateGroupMode _mode = _CreateGroupMode.friends;
  final _nameController = TextEditingController();
  final _majorController = TextEditingController();
  final Set<String> _selectedFriendIds = {};
  bool _loadingFriends = true;
  bool _creating = false;
  List<UserModel> _friends = [];
  String? _universityName;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _majorController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final results = await Future.wait([
      DatabaseService.getFollowingUsers(widget.currentUserId),
      DatabaseService.getUserUniversity(widget.currentUserId),
    ]);

    if (!mounted) return;
    setState(() {
      _friends = results[0] as List<UserModel>;
      final uni = results[1] as Map<String, String?>;
      _universityName = uni['universityName'] ?? '';
      _loadingFriends = false;
    });
  }

  Future<void> _createGroup() async {
    if (_creating) return;

    if (_mode == _CreateGroupMode.study) {
      if (_nameController.text.trim().isEmpty) {
        _showError('يرجى إدخال اسم الجروب');
        return;
      }
      if (_majorController.text.trim().isEmpty) {
        _showError('يرجى إدخال التخصص');
        return;
      }
    } else if (_selectedFriendIds.isEmpty) {
      _showError('اختر صديقاً واحداً على الأقل');
      return;
    }

    setState(() => _creating = true);
    try {
      final groupName = _mode == _CreateGroupMode.friends
          ? 'مجموعة أصدقاء'
          : _nameController.text.trim();

      final groupId = await ChatService.createGroup(
        adminId: widget.currentUserId,
        name: groupName,
        type: _mode == _CreateGroupMode.friends
            ? GroupType.friends
            : GroupType.study,
        major: _mode == _CreateGroupMode.study
            ? _majorController.text.trim()
            : null,
        initialMembers: _mode == _CreateGroupMode.friends
            ? _selectedFriendIds.toList()
            : null,
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => GroupChatRoomPage(
            groupId: groupId,
            currentUserId: widget.currentUserId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString().replaceFirst('StateError: ', ''));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('إنشاء جروب'),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'نوع الجروب',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _GroupTypeSelector(
                    mode: _mode,
                    onChanged: (mode) => setState(() => _mode = mode),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (_mode == _CreateGroupMode.study) ...[
                    _buildStudyFields(textTheme),
                  ] else ...[
                    _buildFriendsPicker(textTheme),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: FilledButton(
                onPressed: _creating ? null : _createGroup,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  ),
                ),
                child: _creating
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _mode == _CreateGroupMode.friends
                            ? 'إنشاء مجموعة أصدقاء'
                            : 'إنشاء جروب دراسة',
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudyFields(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _nameController,
          textInputAction: TextInputAction.next,
          decoration: _inputDecoration('اسم الجروب', Icons.groups_rounded),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _majorController,
          textInputAction: TextInputAction.done,
          decoration: _inputDecoration('التخصص', Icons.school_outlined),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.apartment_rounded, color: AppColors.secondary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الجامعة',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (_universityName ?? '').isEmpty
                          ? 'حدّد جامعتك من الملف الشخصي'
                          : _universityName!,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'جروب دراسة عام: يمكن لأي طالب من نفس الجامعة والتخصص البحث عنه والانضمام لاحقاً.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildFriendsPicker(TextTheme textTheme) {
    if (_loadingFriends) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_friends.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(
              Icons.people_outline_rounded,
              size: 48,
              color: AppColors.textMuted.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'لا يوجد أصدقاء في قائمة المتابَعين',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'اختر الأصدقاء',
          style: textTheme.titleSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'سيتم إضافتهم فوراً إلى المجموعة الخاصة',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        ..._friends.map((friend) {
          final selected = _selectedFriendIds.contains(friend.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                onTap: () {
                  setState(() {
                    if (selected) {
                      _selectedFriendIds.remove(friend.id);
                    } else {
                      _selectedFriendIds.add(friend.id);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.border,
                      width: selected ? 1.5 : 0.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      UserAvatar(imageUrl: friend.profilePicture, radius: 22),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          friend.name,
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Checkbox(
                        value: selected,
                        activeColor: AppColors.primary,
                        onChanged: (_) {
                          setState(() {
                            if (selected) {
                              _selectedFriendIds.remove(friend.id);
                            } else {
                              _selectedFriendIds.add(friend.id);
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.textMuted),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}

class _GroupTypeSelector extends StatelessWidget {
  final _CreateGroupMode mode;
  final ValueChanged<_CreateGroupMode> onChanged;

  const _GroupTypeSelector({
    required this.mode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TypeChip(
            label: 'مجموعة أصدقاء',
            icon: Icons.lock_outline_rounded,
            subtitle: 'خاصة',
            selected: mode == _CreateGroupMode.friends,
            onTap: () => onChanged(_CreateGroupMode.friends),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _TypeChip(
            label: 'جروب دراسة',
            icon: Icons.public_rounded,
            subtitle: 'عام',
            selected: mode == _CreateGroupMode.study,
            onTap: () => onChanged(_CreateGroupMode.study),
          ),
        ),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 0.5,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: selected
                      ? AppColors.primary
                      : AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
