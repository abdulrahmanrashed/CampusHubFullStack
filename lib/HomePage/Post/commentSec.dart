import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/auto_direction_text.dart';
import 'package:campushub/core/widgets/user_avatar.dart';
import 'package:campushub/profile/profile.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/Comment.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CommentSection extends StatefulWidget {
  final String postId;
  final String currentUserId;
  final FeedItemSource? postSource;
  final String? socialAuthorId;
  final String? universityId;

  const CommentSection({
    super.key,
    required this.postId,
    required this.currentUserId,
    this.postSource,
    this.socialAuthorId,
    this.universityId,
  });

  @override
  State<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<CommentSection> {
  List<Comment> comments = [];
  bool _isLoading = false;
  final Map<String, bool> _expandedReplies = {};
  final TextEditingController _controller = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  Set<String> _likedCommentIds = {};

  String? _replyingToId;
  String? _replyingToName;

  @override
  void initState() {
    super.initState();
    fetchComments();
  }

  @override
  void dispose() {
    _controller.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  Future<void> fetchComments() async {
    setState(() => _isLoading = true);

    final fetched = await DatabaseService.getComments(widget.postId);
    final likedIds = await DatabaseService.getLikedCommentIds(
      widget.currentUserId,
      fetched.map((c) => c.id).toList(),
    );

    if (mounted) {
      setState(() {
        comments = fetched;
        _likedCommentIds = likedIds;
        _isLoading = false;
      });
    }
  }

  Future<void> addComment(String text) async {
    if (text.trim().isEmpty) return;

    final parentId = _replyingToId;
    _controller.clear();
    setState(() {
      _replyingToId = null;
      _replyingToName = null;
    });

    await DatabaseService.addComment(
      postId: widget.postId,
      userId: widget.currentUserId,
      text: text,
      parentId: parentId,
      postSource: widget.postSource,
      socialAuthorId: widget.socialAuthorId,
      universityId: widget.universityId,
    );
    await fetchComments();
  }

  List<Comment> get _topLevelComments =>
      comments.where((c) => c.parentId == null).toList()
        ..sort(Comment.compareByEngagement);

  List<Comment> _repliesFor(String parentId) =>
      comments.where((r) => r.parentId == parentId).toList()
        ..sort(Comment.compareByEngagement);

  String formatTimestamp(Timestamp timestamp) {
    final now = DateTime.now();
    final date = timestamp.toDate();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return DateFormat('d MMM').format(date);
  }

  void _onLikeToggled(String commentId, bool isLiked, int likesCount) {
    setState(() {
      if (isLiked) {
        _likedCommentIds.add(commentId);
      } else {
        _likedCommentIds.remove(commentId);
      }

      final index = comments.indexWhere((c) => c.id == commentId);
      if (index == -1) return;

      comments[index] = comments[index].copyWith(likesCount: likesCount);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.97,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusXl),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  _isLoading && comments.isEmpty
                      ? 'Comments'
                      : 'Comments (${comments.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),
              Expanded(
                child: _isLoading && comments.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : comments.isEmpty
                        ? _buildEmptyState(context)
                        : ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.only(
                              top: AppSpacing.sm,
                              bottom: AppSpacing.xl,
                            ),
                            itemCount: _topLevelComments.length,
                            itemBuilder: (context, index) {
                              return _buildThread(_topLevelComments[index]);
                            },
                          ),
              ),
              _buildInputArea(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 48,
              color: AppColors.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No comments yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Start the conversation',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThread(Comment comment) {
    final replies = _repliesFor(comment.id);
    final isExpanded = _expandedReplies[comment.id] ?? false;

    return Column(
      children: [
        _CommentTile(
          comment: comment,
          currentUserId: widget.currentUserId,
          isParent: true,
          isLiked: _likedCommentIds.contains(comment.id),
          formatTimestamp: formatTimestamp,
          onLikeToggled: _onLikeToggled,
          onReply: () {
            setState(() {
              _replyingToId = comment.id;
              _replyingToName = comment.username;
            });
            _commentFocusNode.requestFocus();
          },
        ),
        if (replies.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xxl + AppSpacing.sm),
            child: Column(
              children: [
                if (!isExpanded)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _expandedReplies[comment.id] = true),
                      icon: const Icon(Icons.subdirectory_arrow_right_rounded,
                          size: 16),
                      label: Text('View ${replies.length} replies'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ),
                if (isExpanded) ...[
                  ...replies.map(
                    (reply) => _CommentTile(
                      comment: reply,
                      currentUserId: widget.currentUserId,
                      isParent: false,
                      isLiked: _likedCommentIds.contains(reply.id),
                      formatTimestamp: formatTimestamp,
                      onLikeToggled: _onLikeToggled,
                      onReply: () {
                        setState(() {
                          _replyingToId = comment.id;
                          _replyingToName = comment.username;
                        });
                        _commentFocusNode.requestFocus();
                      },
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _expandedReplies[comment.id] = false),
                      child: const Text('Hide replies'),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildInputArea(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyingToName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Text(
                    'Replying to ',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    '@$_replyingToName',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => setState(() {
                      _replyingToId = null;
                      _replyingToName = null;
                    }),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.textMuted,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _commentFocusNode,
                  maxLines: 4,
                  minLines: 1,
                  style: Theme.of(context).textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: _replyingToName != null
                        ? 'Write a reply…'
                        : 'Add a comment…',
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusXl),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: () => addComment(_controller.text),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: EdgeInsets.zero,
                  shape: const CircleBorder(),
                ),
                child: const Icon(Icons.arrow_upward_rounded, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatefulWidget {
  final Comment comment;
  final String currentUserId;
  final bool isParent;
  final bool isLiked;
  final String Function(Timestamp) formatTimestamp;
  final void Function(String commentId, bool isLiked, int likesCount)
      onLikeToggled;
  final VoidCallback onReply;

  const _CommentTile({
    required this.comment,
    required this.currentUserId,
    required this.isParent,
    required this.isLiked,
    required this.formatTimestamp,
    required this.onLikeToggled,
    required this.onReply,
  });

  @override
  State<_CommentTile> createState() => _CommentTileState();
}

class _CommentTileState extends State<_CommentTile> {
  late bool _isLiked;
  late int _likesCount;
  bool _isProcessingLike = false;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.isLiked;
    _likesCount = widget.comment.likesCount;
  }

  @override
  void didUpdateWidget(_CommentTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.comment.id != widget.comment.id ||
        oldWidget.isLiked != widget.isLiked) {
      _isLiked = widget.isLiked;
      _likesCount = widget.comment.likesCount;
    } else if (oldWidget.comment.likesCount != widget.comment.likesCount) {
      _likesCount = widget.comment.likesCount;
    }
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

    widget.onLikeToggled(widget.comment.id, _isLiked, _likesCount);

    try {
      if (wasLiked) {
        await DatabaseService.unlikeComment(
          widget.currentUserId,
          widget.comment.id,
        );
      } else {
        await DatabaseService.likeComment(
          widget.currentUserId,
          widget.comment.id,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLiked = wasLiked;
          _likesCount = previousCount;
        });
        widget.onLikeToggled(widget.comment.id, wasLiked, previousCount);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update like. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessingLike = false);
    }
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Profile(
          currentUserId: widget.currentUserId,
          visitedUserId: widget.comment.userId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final avatarRadius = widget.isParent ? 18.0 : 14.0;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(
            imageUrl: widget.comment.profilePicture,
            radius: avatarRadius,
            onTap: _openProfile,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _openProfile,
                        child: Text(
                          widget.comment.username,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    Text(
                      widget.formatTimestamp(widget.comment.timestamp),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                AutoDirectionText(
                  widget.comment.text,
                  style: textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    _LikeButton(
                      isLiked: _isLiked,
                      likesCount: _likesCount,
                      isLoading: _isProcessingLike,
                      onTap: _toggleLike,
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    GestureDetector(
                      onTap: widget.onReply,
                      child: Text(
                        'Reply',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LikeButton extends StatelessWidget {
  final bool isLiked;
  final int likesCount;
  final bool isLoading;
  final VoidCallback onTap;

  const _LikeButton({
    required this.isLiked,
    required this.likesCount,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isLiked ? AppColors.like : AppColors.textMuted;

    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 16,
              color: color,
            ),
            if (likesCount > 0) ...[
              const SizedBox(width: AppSpacing.xs),
              Text(
                likesCount.toString(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
