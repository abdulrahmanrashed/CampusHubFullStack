import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/announcements_container.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/home_university.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/auto_direction_text.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/Post.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/university_announcement.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Renders the correct shared-content preview for a chat message.
class SharedContentChatCard extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;
  final String currentUserId;

  const SharedContentChatCard({
    super.key,
    required this.message,
    required this.isMine,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    if (message.isSharedFrankly && message.sharedFrankly != null) {
      return SharedFranklyChatCard(
        payload: message.sharedFrankly!,
        isMine: isMine,
      );
    }
    if (message.isSharedRating && message.sharedRating != null) {
      return SharedRatingChatCard(
        payload: message.sharedRating!,
        isMine: isMine,
        currentUserId: currentUserId,
      );
    }
    if (message.isSharedPost && message.sharedPost != null) {
      return SharedPostChatCard(
        payload: message.sharedPost!,
        isMine: isMine,
        currentUserId: currentUserId,
      );
    }
    return const SizedBox.shrink();
  }
}

/// Interactive shared-post preview rendered inside chat bubbles.
class SharedPostChatCard extends StatelessWidget {
  final SharedPostPayload payload;
  final bool isMine;
  final String currentUserId;

  const SharedPostChatCard({
    super.key,
    required this.payload,
    required this.isMine,
    required this.currentUserId,
  });

  Future<void> _openSharedContent(BuildContext context) async {
    final kind = payload.contentKind;
    final postId = payload.postId;
    if (postId.isEmpty) return;

    if (kind == SharedContentKind.announcement) {
      DocumentSnapshot? doc;
      final universityId = payload.universityId;
      if (universityId != null && universityId.isNotEmpty) {
        // Prefer direct doc fetch by ID in announcements collection.
        doc = await universityAnnouncementsRef.doc(postId).get();
      } else {
        doc = await universityAnnouncementsRef.doc(postId).get();
      }

      if (!doc.exists || !context.mounted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر فتح الإعلان')),
          );
        }
        return;
      }

      final announcement = UniversityAnnouncement.fromDoc(doc);
      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AnnouncementDetailsPage(
            announcement: announcement,
            currentUserId: currentUserId,
          ),
        ),
      );
      return;
    }

    if (kind == SharedContentKind.socialPost) {
      final authorId = payload.postAuthorId?.trim() ?? '';
      if (authorId.isEmpty) {
        _showOpenError(context);
        return;
      }

      final postDoc = await postRef
          .doc(authorId)
          .collection('userPosts')
          .doc(postId)
          .get();
      if (!context.mounted) return;
      if (!postDoc.exists) {
        _showOpenError(context);
        return;
      }

      final post = Post.fromDoc(postDoc);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => _SharedPostPage(
            text: post.text,
            imageUrl: post.image,
          ),
        ),
      );
      return;
    }

    // University post: try nested collection by universityId when available.
    DocumentSnapshot? postDoc;
    final universityId = payload.universityId?.trim() ?? '';
    if (universityId.isNotEmpty) {
      postDoc = await universityPostsRef
          .doc(universityId)
          .collection('userPostsUniversity')
          .doc(postId)
          .get();
    }

    if (postDoc == null || !postDoc.exists) {
      final query = await FirebaseFirestore.instance
          .collectionGroup('userPostsUniversity')
          .where(FieldPath.documentId, isEqualTo: postId)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) postDoc = query.docs.first;
    }

    if (postDoc == null || !postDoc.exists || !context.mounted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح المنشور')),
        );
      }
      return;
    }

    final post = PostUniversity.fromDoc(postDoc);
    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _SharedPostPage(
          text: post.text,
          imageUrl: post.image,
        ),
      ),
    );
  }

  void _showOpenError(BuildContext context) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذر فتح المنشور')),
    );
  }

  bool get _isAnnouncement =>
      payload.contentKind == SharedContentKind.announcement;

  bool get _hasPreviewImage {
    final url = payload.postImage.trim().toLowerCase();
    if (url.isEmpty) return false;
    // Skip non-image attachments (e.g. PDF docs).
    if (url.contains('.pdf') || url.contains('application/pdf')) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _hasPreviewImage;
    final borderColor = isMine
        ? Colors.white.withValues(alpha: 0.25)
        : AppColors.border;
    final titleColor = isMine ? Colors.white : const Color(0xFF1E293B);
    final subColor =
        isMine ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF64748B);
    final kindLabel = _isAnnouncement ? 'إعلان مشارك' : 'منشور مشارك';
    final viewLabel = _isAnnouncement ? 'عرض الإعلان' : 'عرض المنشور';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openSharedContent(context),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 240,
          decoration: BoxDecoration(
            color: isMine
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasImage)
                CachedNetworkImage(
                  imageUrl: payload.postImage,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    height: 120,
                    color: AppColors.surfaceVariant,
                  ),
                  errorWidget: (_, __, ___) => Container(
                    height: 120,
                    color: AppColors.surfaceVariant,
                    child: const Icon(Icons.broken_image_outlined),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.shortcut_rounded,
                          size: 14,
                          color: subColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          kindLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: subColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      payload.postTitle.isEmpty
                          ? 'منشور'
                          : payload.postTitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                        height: 1.3,
                      ),
                    ),
                    if (payload.postSender.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        payload.postSender,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: subColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isMine
                            ? Colors.white.withValues(alpha: 0.18)
                            : AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        viewLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isMine ? Colors.white : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mysterious anonymous frankly preview.
class SharedFranklyChatCard extends StatelessWidget {
  final SharedFranklyPayload payload;
  final bool isMine;

  const SharedFranklyChatCard({
    super.key,
    required this.payload,
    required this.isMine,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1035), Color(0xFF5B21B6), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: isMine ? 0.28 : 0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
                const SizedBox(width: 6),
                Text(
                  'رسالة صراحة مجهولة',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              payload.franklyText.trim().isEmpty
                  ? '…'
                  : payload.franklyText.trim(),
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'هوية الكاتب مخفية',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mini professor-review card; opens the university ratings tab.
class SharedRatingChatCard extends StatelessWidget {
  final SharedRatingPayload payload;
  final bool isMine;
  final String currentUserId;

  const SharedRatingChatCard({
    super.key,
    required this.payload,
    required this.isMine,
    required this.currentUserId,
  });

  void _openRatings(BuildContext context) {
    final universityId = payload.universityId?.trim() ?? '';
    if (universityId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح صفحة التقييم')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HomeUniversity(
          currentUserId: currentUserId,
          idUniversity: universityId,
          initialTabIndex: HomeUniversity.ratingsTabIndex,
          focusProfessorName: payload.profName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleColor = isMine ? Colors.white : const Color(0xFF1E293B);
    final subColor =
        isMine ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF64748B);
    final borderColor = isMine
        ? Colors.white.withValues(alpha: 0.25)
        : AppColors.border;
    final stars = payload.rating.clamp(0, 5);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openRatings(context),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 250,
          decoration: BoxDecoration(
            color: isMine
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: isMine ? Colors.amber.shade200 : AppColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'تقييم دكتور',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: subColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  payload.profName.trim().isEmpty
                      ? 'دكتور'
                      : payload.profName.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                if (payload.courseName.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    payload.courseName.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: subColor),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: List.generate(5, (i) {
                    final filled = i < stars;
                    return Icon(
                      filled ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 18,
                      color: filled
                          ? (isMine ? Colors.amber.shade200 : AppColors.warning)
                          : subColor.withValues(alpha: 0.55),
                    );
                  }),
                ),
                if (payload.reviewText.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    payload.reviewText.trim(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: titleColor.withValues(alpha: 0.92),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isMine
                        ? Colors.white.withValues(alpha: 0.18)
                        : AppColors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'عرض التقييمات',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isMine ? Colors.white : const Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SharedPostPage extends StatelessWidget {
  final String text;
  final String imageUrl;

  const _SharedPostPage({
    required this.text,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        foregroundColor: const Color(0xFF1E293B),
        title: const Text(
          'المنشور',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AutoDirectionText(
              text,
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Color(0xFF1E293B),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (imageUrl.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
