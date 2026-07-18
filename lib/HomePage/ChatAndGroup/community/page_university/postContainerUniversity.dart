import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/core/utils/format_helpers.dart';
import 'package:campushub/HomePage/Post/commentSec.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/auto_direction_text.dart';
import 'package:campushub/core/widgets/post_action_button.dart';
import 'package:campushub/core/widgets/share_to_chat_sheet.dart';
import 'package:campushub/core/widgets/shimmer_loading.dart';
import 'package:campushub/core/widgets/user_avatar.dart';
import 'package:campushub/core/widgets/content_report_menu.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/widgets/university_page_widgets.dart';
import 'package:campushub/profile/profile.dart';
import 'package:campushub/core/widgets/post_view_detector.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/post_view_tracker.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class PostContainerUniversity extends StatefulWidget {
  final String currentUserId;
  final PostUniversity post;
  final UserModel? initialAuthor;

  const PostContainerUniversity({
    super.key,
    required this.currentUserId,
    required this.post,
    this.initialAuthor,
  });

  @override
  State<PostContainerUniversity> createState() => _PostContainerUniversityState();
}

class _PostContainerUniversityState extends State<PostContainerUniversity> {
  bool _isLiked = false;
  late int _likesCount;
  late int _viewsCount;
  bool _isProcessingLike = false;
  UserModel? author;
  bool _loadingAuthor = true;

  @override
  void initState() {
    super.initState();
    _likesCount = widget.post.likes;
    _viewsCount = widget.post.viewsCount;
    if (widget.initialAuthor != null) {
      author = widget.initialAuthor;
      _loadingAuthor = false;
    } else {
      _fetchAuthorData();
    }
    _initPostLikes();
  }

  @override
  void didUpdateWidget(PostContainerUniversity oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.id != widget.post.id) {
      _likesCount = widget.post.likes;
      _viewsCount = widget.post.viewsCount;
      _initPostLikes();
    }
  }

  Future<void> _initPostLikes() async {
    final isLiked = await DatabaseService.isUniversityPostLiked(
      widget.currentUserId,
      widget.post,
    );
    if (mounted) setState(() => _isLiked = isLiked);
  }

  Future<void> _toggleLike() async {
    if (_isProcessingLike) return;

    final wasLiked = _isLiked;
    final previousCount = _likesCount;

    setState(() {
      _isProcessingLike = true;
      _isLiked = !wasLiked;
      _likesCount = wasLiked
          ? (_likesCount > 0 ? _likesCount - 1 : 0)
          : _likesCount + 1;
    });

    try {
      if (wasLiked) {
        await DatabaseService.unlikeUniversityPost(
          widget.currentUserId,
          widget.post,
        );
      } else {
        await DatabaseService.likeUniversityPost(
          widget.currentUserId,
          widget.post,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLiked = wasLiked;
          _likesCount = previousCount;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update like. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessingLike = false);
    }
  }

  Future<void> _fetchAuthorData() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.post.authorId)
          .get();

      if (userDoc.exists && mounted) {
        setState(() {
          author = UserModel.fromDoc(userDoc);
          _loadingAuthor = false;
        });
      } else {
        _handleMissingAuthor();
      }
    } catch (e) {
      _handleMissingAuthor();
    }
  }

  void _handleMissingAuthor() {
    if (!mounted) return;
    setState(() {
      author = UserModel(
        id: widget.post.authorId,
        name: 'Unknown user',
        profilePicture: '',
        email: '',
        bio: '',
        university_n: '',
      );
      _loadingAuthor = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingAuthor || author == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: CommunityPostShimmer(),
      );
    }

    final textTheme = Theme.of(context).textTheme;

    return PostViewDetector(
      target: PostViewTarget.university(
        postId: widget.post.id,
        authorId: widget.post.authorId,
        universityId: widget.post.universityId,
      ),
      onViewRecorded: (recorded) {
        if (recorded && mounted) setState(() => _viewsCount++);
      },
      child: UniversitySurfaceCard(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(
                imageUrl: author!.profilePicture,
                radius: 20,
                onTap: _openProfile,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: _openProfile,
                      child: Text(author!.name, style: textTheme.titleMedium),
                    ),
                    Text(
                      _formatDate(widget.post.timestamp),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const ContentReportMenu(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AutoDirectionReadMore(
            widget.post.text,
            style: textTheme.bodyMedium,
            trimLines: 4,
            moreStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
            lessStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          if (widget.post.image.isNotEmpty) _buildPostImage(),
          const SizedBox(height: AppSpacing.sm),
          PostActionRow(
            showTopBorder: false,
            likeButton: PostActionButton(
              icon: _isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _isLiked ? AppColors.like : AppColors.textSecondary,
              label: _likesCount > 0 ? _likesCount.toString() : 'Like',
              isActive: _isLiked,
              onTap: _toggleLike,
            ),
            commentButton: PostActionButton(
              icon: Icons.chat_bubble_outline_rounded,
              color: AppColors.textSecondary,
              label: '',
              onTap: _showComments,
            ),
            viewsButton: PostActionButton(
              icon: Icons.visibility_outlined,
              color: AppColors.textSecondary,
              label: _viewsCount > 0 ? formatCompactCount(_viewsCount) : '',
            ),
            shareButton: PostActionButton(
              icon: Icons.send_rounded,
              color: AppColors.textSecondary,
              label: '',
              onTap: _sharePost,
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildPostImage() {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: GestureDetector(
          onTap: _showFullImage,
          child: CachedNetworkImage(
            imageUrl: widget.post.image,
            height: 220,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
              height: 220,
              color: AppColors.surfaceVariant,
            ),
            errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined),
          ),
        ),
      ),
    );
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Profile(
          currentUserId: widget.currentUserId,
          visitedUserId: author!.id,
        ),
      ),
    );
  }

  void _showComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentSection(
        postId: widget.post.id,
        currentUserId: widget.currentUserId,
        postSource: FeedItemSource.university,
        universityId: widget.post.universityId,
      ),
    );
  }

  void _sharePost() {
    final snippet = widget.post.text.trim();
    final title = snippet.isEmpty
        ? 'منشور جامعي'
        : (snippet.length > 90 ? '${snippet.substring(0, 90)}…' : snippet);

    showShareToChatSheet(
      context: context,
      currentUserId: widget.currentUserId,
      content: SharedPostPayload(
        postId: widget.post.id,
        postTitle: title,
        postSender: author?.name ?? 'طالب',
        postImage: widget.post.image,
        contentKind: SharedContentKind.universityPost,
        universityId: widget.post.universityId,
      ),
    );
  }

  void _showFullImage() {
    showDialog(
      context: context,
      builder: (context) => Stack(
        children: [
          InteractiveViewer(
            child: Center(
              child: CachedNetworkImage(imageUrl: widget.post.image),
            ),
          ),
          Positioned(
            top: 40,
            right: 16,
            child: IconButton.filled(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(Timestamp timestamp) {
    final date = timestamp.toDate();
    return '${date.day}/${date.month} · ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
