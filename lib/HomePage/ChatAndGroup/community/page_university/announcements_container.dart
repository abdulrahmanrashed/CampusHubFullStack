import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/widgets/university_page_widgets.dart';
import 'package:campushub/HomePage/Post/commentSec.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/content_report_menu.dart';
import 'package:campushub/core/widgets/share_to_chat_sheet.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/university_announcement.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

void _openShareAnnouncementSheet({
  required BuildContext context,
  required String currentUserId,
  required UniversityAnnouncement announcement,
}) {
  final title = announcement.title.trim().isEmpty
      ? 'إعلان جامعي'
      : announcement.title.trim();
  final attachment = announcement.attachmentUrl.trim();
  final lower = attachment.toLowerCase();
  final imageUrl = (attachment.isNotEmpty &&
          !lower.contains('.pdf') &&
          !lower.contains('application/pdf'))
      ? attachment
      : '';

  showShareToChatSheet(
    context: context,
    currentUserId: currentUserId,
    content: SharedPostPayload(
      postId: announcement.id,
      postTitle: title,
      postSender: 'إعلان رسمي · ${announcement.category}',
      postImage: imageUrl,
      contentKind: SharedContentKind.announcement,
      universityId: announcement.universityId,
    ),
  );
}

/// Official academic news list for the university page.
class UniversityAnnouncementsList extends StatelessWidget {
  final String universityId;
  final String currentUserId;

  const UniversityAnnouncementsList({
    super.key,
    required this.universityId,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<UniversityAnnouncement>>(
      stream: DatabaseService.watchUniversityAnnouncements(universityId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const UniversityEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'تعذر تحميل الإعلانات',
            subtitle: 'تحقق من الاتصال وحاول مرة أخرى',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final announcements =
            snapshot.data ?? const <UniversityAnnouncement>[];
        if (announcements.isEmpty) {
          return const UniversityEmptyState(
            icon: Icons.campaign_outlined,
            title: 'لا توجد إعلانات رسمية بعد',
            subtitle:
                'ستظهر هنا جداول الامتحانات ومواعيد السحب والإضافة والأخبار الأكاديمية',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            0,
            AppSpacing.sm,
            0,
            AppSpacing.xxxl,
          ),
          itemCount: announcements.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            return AnnouncementCard(
              announcement: announcements[index],
              currentUserId: currentUserId,
            );
          },
        );
      },
    );
  }
}

class AnnouncementCard extends StatefulWidget {
  final UniversityAnnouncement announcement;
  final String currentUserId;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    required this.currentUserId,
  });

  @override
  State<AnnouncementCard> createState() => _AnnouncementCardState();
}

class _AnnouncementCardState extends State<AnnouncementCard> {
  late UniversityAnnouncement _announcement;
  AnnouncementReaction _reaction = AnnouncementReaction.none;
  bool _reactionLoading = false;

  @override
  void initState() {
    super.initState();
    _announcement = widget.announcement;
    _loadReaction();
  }

  @override
  void didUpdateWidget(AnnouncementCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.announcement.id != widget.announcement.id) {
      _announcement = widget.announcement;
      _loadReaction();
    } else {
      // Keep optimistic interaction counts if local reaction active;
      // otherwise sync counters from stream.
      _announcement = widget.announcement.copyWith(
        likesCount: widget.announcement.likesCount,
        dislikesCount: widget.announcement.dislikesCount,
        commentsCount: widget.announcement.commentsCount,
      );
    }
  }

  Future<void> _loadReaction() async {
    final reaction = await DatabaseService.getAnnouncementReaction(
      announcementId: _announcement.id,
      userId: widget.currentUserId,
    );
    if (mounted) setState(() => _reaction = reaction);
  }

  Future<void> _setReaction(AnnouncementReaction next) async {
    if (_reactionLoading) return;

    final previous = _reaction;
    final previousLikes = _announcement.likesCount;
    final previousDislikes = _announcement.dislikesCount;

    var likes = previousLikes;
    var dislikes = previousDislikes;
    if (previous == AnnouncementReaction.like) likes = (likes - 1).clamp(0, 1 << 30);
    if (previous == AnnouncementReaction.dislike) {
      dislikes = (dislikes - 1).clamp(0, 1 << 30);
    }

    final applied =
        previous == next ? AnnouncementReaction.none : next;
    if (applied == AnnouncementReaction.like) likes += 1;
    if (applied == AnnouncementReaction.dislike) dislikes += 1;

    setState(() {
      _reactionLoading = true;
      _reaction = applied;
      _announcement = _announcement.copyWith(
        likesCount: likes,
        dislikesCount: dislikes,
      );
    });

    try {
      await DatabaseService.setAnnouncementReaction(
        announcementId: _announcement.id,
        userId: widget.currentUserId,
        reaction: applied,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reaction = previous;
        _announcement = _announcement.copyWith(
          likesCount: previousLikes,
          dislikesCount: previousDislikes,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تحديث التفاعل')),
      );
    } finally {
      if (mounted) setState(() => _reactionLoading = false);
    }
  }

  void _openComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentSection(
        postId: _announcement.id,
        currentUserId: widget.currentUserId,
      ),
    );
  }

  void _openDetails() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AnnouncementDetailsPage(
          announcement: _announcement,
          currentUserId: widget.currentUserId,
        ),
      ),
    );
  }

  void _shareAnnouncement() {
    _openShareAnnouncementSheet(
      context: context,
      currentUserId: widget.currentUserId,
      announcement: _announcement,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AnnouncementCategory.accentColor(_announcement.category);
    final snippet = _announcement.content.length > 110
        ? '${_announcement.content.substring(0, 110).trim()}…'
        : _announcement.content;
    final dateLabel = DateFormat('d MMM yyyy • HH:mm')
        .format(_announcement.createdAt.toDate());

    return UniversitySurfaceCard(
      accentColor: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: _openDetails,
            borderRadius: BorderRadius.circular(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AnnouncementCategory.badgeBackground(
                          _announcement.category,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        AnnouncementCategory.icon(_announcement.category),
                        color: accent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _announcement.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          _CategoryBadge(
                            label: _announcement.category,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                    const ContentReportMenu(),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  snippet,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF475569),
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (_announcement.hasImageAttachment) ...[
                  const SizedBox(height: AppSpacing.md),
                  _AnnouncementImagePreview(
                    imageUrl: _announcement.attachmentUrl,
                  ),
                ] else if (_announcement.hasAttachment) ...[
                  const SizedBox(height: AppSpacing.md),
                  _DocumentAttachmentChip(
                    url: _announcement.attachmentUrl,
                    accent: accent,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.textMuted.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      dateLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'التفاصيل',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 12,
                      color: AppColors.textMuted.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 4),
          _AnnouncementActions(
            likes: _announcement.likesCount,
            dislikes: _announcement.dislikesCount,
            comments: _announcement.commentsCount,
            reaction: _reaction,
            onLike: () => _setReaction(AnnouncementReaction.like),
            onDislike: () => _setReaction(AnnouncementReaction.dislike),
            onComment: _openComments,
            onShare: _shareAnnouncement,
          ),
        ],
      ),
    );
  }
}

class AnnouncementDetailsPage extends StatefulWidget {
  final UniversityAnnouncement announcement;
  final String currentUserId;

  const AnnouncementDetailsPage({
    super.key,
    required this.announcement,
    required this.currentUserId,
  });

  @override
  State<AnnouncementDetailsPage> createState() =>
      _AnnouncementDetailsPageState();
}

class _AnnouncementDetailsPageState extends State<AnnouncementDetailsPage> {
  late UniversityAnnouncement _announcement;
  AnnouncementReaction _reaction = AnnouncementReaction.none;
  bool _reactionLoading = false;

  static const Color _pageBg = Color(0xFFF8FAFC);

  @override
  void initState() {
    super.initState();
    _announcement = widget.announcement;
    _loadReaction();
  }

  Future<void> _loadReaction() async {
    final reaction = await DatabaseService.getAnnouncementReaction(
      announcementId: _announcement.id,
      userId: widget.currentUserId,
    );
    if (mounted) setState(() => _reaction = reaction);
  }

  Future<void> _setReaction(AnnouncementReaction next) async {
    if (_reactionLoading) return;

    final previous = _reaction;
    final previousLikes = _announcement.likesCount;
    final previousDislikes = _announcement.dislikesCount;

    var likes = previousLikes;
    var dislikes = previousDislikes;
    if (previous == AnnouncementReaction.like) likes = (likes - 1).clamp(0, 1 << 30);
    if (previous == AnnouncementReaction.dislike) {
      dislikes = (dislikes - 1).clamp(0, 1 << 30);
    }

    final applied =
        previous == next ? AnnouncementReaction.none : next;
    if (applied == AnnouncementReaction.like) likes += 1;
    if (applied == AnnouncementReaction.dislike) dislikes += 1;

    setState(() {
      _reactionLoading = true;
      _reaction = applied;
      _announcement = _announcement.copyWith(
        likesCount: likes,
        dislikesCount: dislikes,
      );
    });

    try {
      await DatabaseService.setAnnouncementReaction(
        announcementId: _announcement.id,
        userId: widget.currentUserId,
        reaction: applied,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reaction = previous;
        _announcement = _announcement.copyWith(
          likesCount: previousLikes,
          dislikesCount: previousDislikes,
        );
      });
    } finally {
      if (mounted) setState(() => _reactionLoading = false);
    }
  }

  void _openComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentSection(
        postId: _announcement.id,
        currentUserId: widget.currentUserId,
      ),
    );
  }

  void _shareAnnouncement() {
    _openShareAnnouncementSheet(
      context: context,
      currentUserId: widget.currentUserId,
      announcement: _announcement,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AnnouncementCategory.accentColor(_announcement.category);
    final dateLabel = DateFormat('EEEE، d MMMM yyyy — HH:mm')
        .format(_announcement.createdAt.toDate());

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _pageBg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        foregroundColor: const Color(0xFF1E293B),
        title: const Text(
          'تفاصيل الإعلان',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
        actions: const [
          ContentReportMenu(),
          SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CategoryBadge(label: _announcement.category, color: accent),
            const SizedBox(height: 14),
            Text(
              _announcement.title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
                letterSpacing: -0.4,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    dateLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.article_outlined, size: 18, color: accent),
                      const SizedBox(width: 8),
                      const Text(
                        'نص الإعلان الرسمي',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _announcement.content,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.6,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ),
            if (_announcement.hasImageAttachment) ...[
              const SizedBox(height: 16),
              _AnnouncementImagePreview(
                imageUrl: _announcement.attachmentUrl,
                height: 280,
              ),
            ] else if (_announcement.hasAttachment) ...[
              const SizedBox(height: 16),
              _DocumentAttachmentChip(
                url: _announcement.attachmentUrl,
                accent: accent,
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: _AnnouncementActions(
                likes: _announcement.likesCount,
                dislikes: _announcement.dislikesCount,
                comments: _announcement.commentsCount,
                reaction: _reaction,
                onLike: () => _setReaction(AnnouncementReaction.like),
                onDislike: () => _setReaction(AnnouncementReaction.dislike),
                onComment: _openComments,
                onShare: _shareAnnouncement,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementActions extends StatelessWidget {
  final int likes;
  final int dislikes;
  final int comments;
  final AnnouncementReaction reaction;
  final VoidCallback onLike;
  final VoidCallback onDislike;
  final VoidCallback onComment;
  final VoidCallback? onShare;

  const _AnnouncementActions({
    required this.likes,
    required this.dislikes,
    required this.comments,
    required this.reaction,
    required this.onLike,
    required this.onDislike,
    required this.onComment,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final liked = reaction == AnnouncementReaction.like;
    final disliked = reaction == AnnouncementReaction.dislike;

    return Row(
      children: [
        _ActionChip(
          icon: liked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
          label: likes > 0 ? likes.toString() : 'تفاعل',
          active: liked,
          activeColor: AppColors.primary,
          onTap: onLike,
        ),
        _ActionChip(
          icon: disliked
              ? Icons.thumb_down_alt_rounded
              : Icons.thumb_down_alt_outlined,
          label: dislikes > 0 ? dislikes.toString() : '',
          active: disliked,
          activeColor: AppColors.error,
          onTap: onDislike,
        ),
        _ActionChip(
          icon: Icons.chat_bubble_outline_rounded,
          label: comments > 0 ? comments.toString() : 'تعليقات',
          active: false,
          activeColor: AppColors.secondary,
          onTap: onComment,
        ),
        if (onShare != null)
          _ActionChip(
            icon: Icons.share_rounded,
            label: 'مشاركة',
            active: false,
            activeColor: AppColors.primary,
            onTap: onShare!,
          ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? activeColor : AppColors.textSecondary,
            ),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? activeColor : AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnnouncementImagePreview extends StatelessWidget {
  final String imageUrl;
  final double height;

  const _AnnouncementImagePreview({
    required this.imageUrl,
    this.height = 200,
  });

  void _openZoomViewer(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.92),
        pageBuilder: (_, __, ___) => _InAppImageZoomViewer(imageUrl: imageUrl),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openZoomViewer(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            CachedNetworkImage(
              imageUrl: imageUrl,
              width: double.infinity,
              height: height,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                height: height,
                color: const Color(0xFFF1F5F9),
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (_, __, ___) => Container(
                height: height,
                color: const Color(0xFFF1F5F9),
                child: const Center(
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.zoom_in_rounded, size: 14, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      'تكبير',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen in-app pinch-to-zoom viewer (no external browser).
class _InAppImageZoomViewer extends StatelessWidget {
  final String imageUrl;

  const _InAppImageZoomViewer({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 5,
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const CircularProgressIndicator(
                    color: Colors.white,
                  ),
                  errorWidget: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.45),
                ),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
            const Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Text(
                'استخدم إصبعيك للتكبير والتصغير',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentAttachmentChip extends StatelessWidget {
  final String url;
  final Color accent;

  const _DocumentAttachmentChip({
    required this.url,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    // Non-image attachment: if Cloudinary returns an image transform later
    // it will use the image preview path. For PDFs, show in-app notice only.
    final isImage = url.toLowerCase().contains('/image/upload') ||
        url.toLowerCase().endsWith('.png') ||
        url.toLowerCase().endsWith('.jpg') ||
        url.toLowerCase().endsWith('.jpeg') ||
        url.toLowerCase().endsWith('.webp');

    if (isImage) {
      return _AnnouncementImagePreview(imageUrl: url);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.picture_as_pdf_rounded, color: accent),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'مرفق مستند رسمي مرفق مع الإعلان',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _CategoryBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
