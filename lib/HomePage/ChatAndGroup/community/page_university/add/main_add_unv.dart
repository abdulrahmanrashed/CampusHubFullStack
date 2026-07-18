import 'package:campushub/HomePage/ChatAndGroup/community/page_university/add/add_announcement_university.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/add/add_file_university.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/add/add_frankly_university.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/add/add_major.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/add/add_posts_university.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/add/add_professor_review.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

/// Student contribution hub — enrolled students share posts, frankly, and majors.
/// Followers from outside can visit and interact elsewhere; this screen is for
/// contributing, with a clear permission cue for who can post.
class MainAddUnv extends StatelessWidget {
  final String currentUserId;
  final String idUniversity;

  /// Display name of the college (used in the students-only hint).
  final String? universityName;

  /// True when the current user is enrolled at this college (primary university).
  /// Defaults to `true` so existing call sites keep working; pass `isPrimary`
  /// from [UniversityFollowController] when available.
  final bool canContribute;

  const MainAddUnv({
    super.key,
    required this.currentUserId,
    required this.idUniversity,
    this.universityName,
    this.canContribute = true,
  });

  static const Color _pageBg = Color(0xFFF8FAFC);
  static const Color _titleColor = Color(0xFF1E293B);

  String get _collegeLabel {
    final name = universityName?.trim();
    if (name == null || name.isEmpty) return 'this college';
    return name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _pageBg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _titleColor,
        title: const Text(
          'Share',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: _titleColor,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Share with your College',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: _titleColor,
                        letterSpacing: -0.5,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'This is your space to contribute. Help your classmates by sharing majors, secret thoughts, or posts!',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.45,
                        color: AppColors.textSecondary.withValues(alpha: 0.95),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.diversity_3_rounded,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
            ],
          ),
          if (canContribute) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    size: 16,
                    color: Color(0xFF059669),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'You\'re a $_collegeLabel student — you can post here',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                _ContributionTile(
                  title: 'إضافة إعلان رسمي',
                  subtitle: 'جداول امتحانات، سحب وإضافة، وأخبار أكاديمية رسمية',
                  icon: Icons.campaign_rounded,
                  iconBg: const Color(0xFFDBEAFE),
                  iconColor: const Color(0xFF1D4ED8),
                  showLock: !canContribute,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddAnnouncementUniversity(
                        currentUserId: currentUserId,
                        idUniversity: idUniversity,
                      ),
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 72,
                  endIndent: 16,
                  color: Color(0xFFE2E8F0),
                ),
                _ContributionTile(
                  title: 'University post',
                  subtitle: 'Share news, photos, or updates with classmates',
                  icon: Icons.article_outlined,
                  iconBg: const Color(0xFFDBEAFE),
                  iconColor: AppColors.primary,
                  showLock: !canContribute,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddPostsUniversity(
                        currentUserId: currentUserId,
                        idUniversity: idUniversity,
                      ),
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 72,
                  endIndent: 16,
                  color: Color(0xFFE2E8F0),
                ),
                _ContributionTile(
                  title: 'Frankly confession',
                  subtitle: 'Send an anonymous message to your campus',
                  icon: Icons.lock_outline_rounded,
                  iconBg: const Color(0xFFF3E8FF),
                  iconColor: AppColors.secondary,
                  showLock: !canContribute,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddFranklyUniversity(
                        currentUserId: currentUserId,
                        idUniversity: idUniversity,
                      ),
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 72,
                  endIndent: 16,
                  color: Color(0xFFE2E8F0),
                ),
                _ContributionTile(
                  title: 'Add major',
                  subtitle: 'Help build your university majors list',
                  icon: Icons.menu_book_rounded,
                  iconBg: const Color(0xFFCFFAFE),
                  iconColor: const Color(0xFF0891B2),
                  showLock: !canContribute,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddMajorUniversity(
                        currentUserId: currentUserId,
                        idUniversity: idUniversity,
                      ),
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 72,
                  endIndent: 16,
                  color: Color(0xFFE2E8F0),
                ),
                _ContributionTile(
                  title: 'Upload file',
                  subtitle: 'Share books, notes, or study materials by major',
                  icon: Icons.upload_file_rounded,
                  iconBg: const Color(0xFFFEF3C7),
                  iconColor: const Color(0xFFD97706),
                  showLock: !canContribute,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddFileUniversity(
                        currentUserId: currentUserId,
                        idUniversity: idUniversity,
                      ),
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 72,
                  endIndent: 16,
                  color: Color(0xFFE2E8F0),
                ),
                _ContributionTile(
                  title: 'Rate a professor',
                  subtitle: 'Share a course review with star rating',
                  icon: Icons.star_rounded,
                  iconBg: const Color(0xFFFEF3C7),
                  iconColor: AppColors.warning,
                  showLock: !canContribute,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddProfessorReview(
                        currentUserId: currentUserId,
                        idUniversity: idUniversity,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _PermissionHint(
            collegeName: _collegeLabel,
            canContribute: canContribute,
          ),
        ],
      ),
    );
  }
}

class _ContributionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final bool showLock;
  final VoidCallback onTap;

  const _ContributionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.showLock,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 16,
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 22),
                  ),
                  if (showLock)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Icon(
                          Icons.lock_rounded,
                          size: 10,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.textMuted.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionHint extends StatelessWidget {
  final String collegeName;
  final bool canContribute;

  const _PermissionHint({
    required this.collegeName,
    required this.canContribute,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: canContribute
            ? const Color(0xFFF1F5F9)
            : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: canContribute
              ? const Color(0xFFE2E8F0)
              : const Color(0xFFFED7AA),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            canContribute ? Icons.info_outline_rounded : Icons.lock_outline_rounded,
            size: 18,
            color: canContribute
                ? const Color(0xFF64748B)
                : const Color(0xFFEA580C),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Posting is exclusive to $collegeName students. Visitors can view and interact.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: canContribute
                    ? const Color(0xFF64748B)
                    : const Color(0xFF9A3412),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
