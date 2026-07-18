import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:flutter/material.dart';

class ProfileSettings extends StatefulWidget {
  final String currentUserId;

  const ProfileSettings({
    super.key,
    required this.currentUserId,
  });

  @override
  State<ProfileSettings> createState() => _ProfileSettingsState();
}

class _ProfileSettingsState extends State<ProfileSettings> {
  bool _updatingPrivacy = false;
  bool _updatingNotifications = false;

  Future<void> _togglePrivacy(bool isPrivate) async {
    if (_updatingPrivacy) return;
    setState(() => _updatingPrivacy = true);
    try {
      await DatabaseService.updateUserPrivacy(
        userId: widget.currentUserId,
        isPrivate: isPrivate,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحديث إعدادات الخصوصية')),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingPrivacy = false);
    }
  }

  Future<void> _toggleNotifications(bool notificationsEnabled) async {
    if (_updatingNotifications) return;
    setState(() => _updatingNotifications = true);
    try {
      await DatabaseService.updateNotificationsEnabled(
        userId: widget.currentUserId,
        notificationsEnabled: notificationsEnabled,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحديث إعدادات الإشعارات')),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingNotifications = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الإعدادات'),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: StreamBuilder(
        stream: usersRef.doc(widget.currentUserId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('تعذر تحميل الإعدادات'));
          }

          final user = UserModel.fromDoc(snapshot.data!);

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [              
              Align(
              alignment: Alignment.centerRight,
              child: _sectionTitle('الخصوصية والإشعارات'),
),
              const SizedBox(height: AppSpacing.sm),
              _settingsCard(
                children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    title: const Text(
                      'حساب خاص',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      'يجب الموافقة على طلبات المتابعة',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    secondary: const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.primary,
                    ),
                    value: user.isPrivate,
                    activeColor: AppColors.primary,
                    onChanged: _updatingPrivacy
                        ? null
                        : (value) => _togglePrivacy(value),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    title: const Text(
                      'إيقاف الإشعارات',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      'تعطيل إشعارات التطبيق',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    secondary: const Icon(
                      Icons.notifications_off_outlined,
                      color: AppColors.primary,
                    ),
                    value: !user.notificationsEnabled,
                    activeColor: AppColors.primary,
                    onChanged: _updatingNotifications
                        ? null
                        : (muted) => _toggleNotifications(!muted),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.textMuted,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _settingsCard({required List<Widget> children}) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}
