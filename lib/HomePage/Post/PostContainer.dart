import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/Post/commentSec.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/post_action_button.dart';
import 'package:campushub/core/widgets/share_to_chat_sheet.dart';
import 'package:campushub/core/widgets/user_avatar.dart';
import 'package:campushub/profile/profile.dart';
import 'package:campushub/core/widgets/post_view_detector.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/PostService.dart';
import 'package:campushub/service/post_engagement_service.dart';
import 'package:campushub/service/post_view_tracker.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:url_launcher/url_launcher.dart';

/// Cached metadata so the build method stays allocation-free.
class _PostMeta {
  final String metaLine;
  final String universityLabel;

  const _PostMeta({required this.metaLine, required this.universityLabel});
}

/// Pre‑computed text‑direction data so Bidi only runs once per post.
class _PostTextData {
  final String text;
  final TextDirection direction;
  final TextAlign align;

  const _PostTextData({
    required this.text,
    required this.direction,
    required this.align,
  });
}

class PostContainer extends StatefulWidget {
  final FeedItem item;
  final UserModel author;
  final String currentUserId;
  final String? universityName;
  final Set<String>? savedPostIds;
  final bool? initialIsFollowingAuthor;
  final bool? initialIsFollowRequested;
  final bool useStaticMediaPlaceholder;
  final ValueChanged<String>? onPostDeleted;
  final void Function(String postId, String newText)? onPostEdited;

  const PostContainer({
    super.key,
    required this.item,
    required this.author,
    required this.currentUserId,
    this.universityName,
    this.savedPostIds,
    this.initialIsFollowingAuthor,
    this.initialIsFollowRequested,
    this.useStaticMediaPlaceholder = false,
    this.onPostDeleted,
    this.onPostEdited,
  });

  @override
  State<PostContainer> createState() => _PostContainerState();
}

class _PostContainerState extends State<PostContainer> {
  late int _viewsCount;
  bool? _optimisticIsLiked;
  int? _optimisticLikesCount;
  bool? _optimisticIsSaved;
  bool _isFollowingAuthor = false;
  bool _isFollowRequested = false;
  bool _isFollowLoading = false;
  bool _isManagingPost = false;
  String? _localText;
  bool _localIsEdited = false;

  late _PostMeta _meta;
  late _PostTextData _textData;
  late PostViewTarget _viewTarget;

  FeedItem get item => widget.item;
  bool get _isEdited => _localIsEdited || item.isEdited;
  String get _displayText => _localText ?? item.text;

  @override
  void initState() {
    super.initState();
    _viewsCount = item.viewsCount;
    _isFollowingAuthor = widget.initialIsFollowingAuthor ?? false;
    _isFollowRequested = widget.initialIsFollowRequested ?? false;
    _meta = _buildMeta();
    _textData = _buildTextData();
    _viewTarget = _buildViewTarget();
    _initFollowStateIfNeeded();
  }

  @override
  void didUpdateWidget(covariant PostContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _viewsCount = widget.item.viewsCount;
      _optimisticIsLiked = null;
      _optimisticLikesCount = null;
      _optimisticIsSaved = null;
      _isFollowingAuthor = widget.initialIsFollowingAuthor ?? false;
      _isFollowRequested = widget.initialIsFollowRequested ?? false;
      _localText = null;
      _localIsEdited = false;
      _meta = _buildMeta();
      _textData = _buildTextData();
      _viewTarget = _buildViewTarget();
      _initFollowStateIfNeeded();
    } else if (oldWidget.universityName != widget.universityName ||
        oldWidget.item.isEdited != widget.item.isEdited ||
        oldWidget.item.text != widget.item.text) {
      if (oldWidget.item.text == widget.item.text) {
        _localText = null;
      }
      if (!widget.item.isEdited) {
        _localIsEdited = false;
      }
      _meta = _buildMeta();
      _textData = _buildTextData();
    }
  }

  void _initFollowStateIfNeeded() {
    if (widget.initialIsFollowingAuthor != null &&
        widget.initialIsFollowRequested != null) {
      return;
    }
    _initFollowState();
  }

  _PostMeta _buildMeta() {
    final label = widget.universityName != null &&
            widget.universityName!.isNotEmpty
        ? widget.universityName!
        : widget.author.university_n;

    final time = _formatTime(item.timestamp.toDate());
    var metaLine = label.isEmpty ? time : '$time • $label';
    if (_isEdited) {
      metaLine = '$metaLine • معدّل';
    }

    return _PostMeta(metaLine: metaLine, universityLabel: label);
  }

  _PostTextData _buildTextData() {
    final text = _displayText;
    final isRtl = PostService.isRtlText(text);
    final direction = isRtl ? TextDirection.rtl : TextDirection.ltr;
    final align =
        direction == TextDirection.rtl ? TextAlign.right : TextAlign.left;
    return _PostTextData(text: text, direction: direction, align: align);
  }

  PostViewTarget _buildViewTarget() {
    if (item.isUniversity) {
      return PostViewTarget.university(
        postId: item.id,
        authorId: item.authorId,
        universityId: item.universityId!,
      );
    }
    return PostViewTarget.social(
      postId: item.id,
      authorId: item.authorId,
    );
  }

  Future<void> _initFollowState() async {
    if (widget.currentUserId == item.authorId) {
      if (mounted) {
        setState(() {
          _isFollowingAuthor = false;
          _isFollowRequested = false;
        });
      }
      return;
    }
    final following = await DatabaseService.isFollowingUser(
      widget.currentUserId,
      item.authorId,
    );
    final requested = await DatabaseService.hasPendingFollowRequest(
      widget.currentUserId,
      item.authorId,
    );
    if (mounted) {
      setState(() {
        _isFollowingAuthor = following;
        _isFollowRequested = requested && !following;
      });
    }
  }

  void _toggleSave(bool streamIsSaved) {
    final wasSaved = _optimisticIsSaved ?? streamIsSaved;
    setState(() => _optimisticIsSaved = !wasSaved);

    unawaited(
      PostEngagementService.toggleSave(
        postId: item.id,
        currentUserId: widget.currentUserId,
      ).then((_) {
        if (!mounted) return;
        setState(() => _optimisticIsSaved = null);
      }).catchError((_) {
        if (!mounted) return;
        setState(() => _optimisticIsSaved = wasSaved);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update saved post. Please try again.'),
          ),
        );
      }),
    );
  }

  void _toggleLike(bool streamIsLiked, int streamLikesCount) {
    final wasLiked = _optimisticIsLiked ?? streamIsLiked;
    final previousCount = _optimisticLikesCount ?? streamLikesCount;

    setState(() {
      _optimisticIsLiked = !wasLiked;
      _optimisticLikesCount = previousCount + (wasLiked ? -1 : 1);
    });

    unawaited(
      PostEngagementService.toggleLike(
        currentUserId: widget.currentUserId,
        item: item,
        currentlyLiked: wasLiked,
      ).then((_) {
        if (!mounted) return;
        setState(() {
          _optimisticIsLiked = null;
          _optimisticLikesCount = null;
        });
      }).catchError((_) {
        if (!mounted) return;
        setState(() {
          _optimisticIsLiked = wasLiked;
          _optimisticLikesCount = previousCount;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update like. Please try again.'),
          ),
        );
      }),
    );
  }

  Widget _buildSaveSyncedCard({
    required bool streamIsLiked,
    required int streamLikesCount,
    required Widget Function(bool streamIsSaved) builder,
  }) {
    if (widget.savedPostIds != null) {
      return builder(widget.savedPostIds!.contains(item.id));
    }

    return StreamBuilder<bool>(
      stream: PostEngagementService.watchIsPostSaved(
        currentUserId: widget.currentUserId,
        postId: item.id,
      ),
      builder: (context, snapshot) {
        return builder(snapshot.data ?? false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return StreamBuilder<bool>(
      stream: PostEngagementService.watchIsPostLiked(
        currentUserId: widget.currentUserId,
        item: item,
      ),
      builder: (context, likeSnapshot) {
        final streamIsLiked = likeSnapshot.data ?? false;
        final isLiked = _optimisticIsLiked ?? streamIsLiked;

        return StreamBuilder<int>(
          stream: PostEngagementService.watchPostLikesCount(item),
          builder: (context, countSnapshot) {
            final streamLikesCount = countSnapshot.data ?? item.likes;
            final likesCount = _optimisticLikesCount ?? streamLikesCount;

            return _buildSaveSyncedCard(
              streamIsLiked: streamIsLiked,
              streamLikesCount: streamLikesCount,
              builder: (streamIsSaved) {
                final isSaved = _optimisticIsSaved ?? streamIsSaved;

                return PostViewDetector(
                  target: _viewTarget,
                  onViewRecorded: _onViewRecorded,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: _PostCard(
                      textTheme: textTheme,
                      author: widget.author,
                      metaLine: _meta.metaLine,
                      isUniversity: item.isUniversity,
                      textData: _textData,
                      imageUrl: item.image,
                      isLiked: isLiked,
                      likesCount: likesCount,
                      commentsCount: item.commentsCount,
                      viewsCount: _viewsCount,
                      onToggleLike: () => _toggleLike(
                        streamIsLiked,
                        streamLikesCount,
                      ),
                      onShowComments: _showComments,
                      onShowFullImage: _showFullImage,
                      onNavigateToProfile: _navigateToProfile,
                      postId: item.id,
                      currentUserId: widget.currentUserId,
                      postSource: item.source,
                      socialAuthorId:
                          item.isUniversity ? null : item.authorId,
                      universityId: item.universityId,
                      canViewLikers: widget.currentUserId == item.authorId,
                      onShowLikers: _showLikersSheet,
                      currentViewerId: widget.currentUserId,
                      authorId: item.authorId,
                      onMenuSelected: _onPostMenuSelected,
                      isFollowingAuthor: _isFollowingAuthor,
                      isFollowRequested: _isFollowRequested,
                      isFollowLoading: _isFollowLoading,
                      onFollowTap: _followAuthor,
                      isSaved: isSaved,
                      onToggleSave: () => _toggleSave(streamIsSaved),
                      onShare: _sharePost,
                      useStaticMediaPlaceholder:
                          widget.useStaticMediaPlaceholder,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _followAuthor() async {
    if (_isFollowLoading ||
        _isFollowingAuthor ||
        _isFollowRequested ||
        widget.currentUserId == item.authorId) {
      return;
    }

    setState(() => _isFollowLoading = true);
    try {
      final outcome = await DatabaseService.followUser(
        widget.currentUserId,
        item.authorId,
      );
      if (!mounted) return;
      setState(() {
        if (outcome == FollowOutcome.followed) {
          _isFollowingAuthor = true;
          _isFollowRequested = false;
        } else if (outcome == FollowOutcome.requested ||
            outcome == FollowOutcome.alreadyRequested) {
          _isFollowRequested = true;
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not follow user right now.')),
      );
    } finally {
      if (mounted) setState(() => _isFollowLoading = false);
    }
  }

  void _onViewRecorded(bool recorded) {
    if (!recorded || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _viewsCount++);
    });
  }

  static String _formatTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  void _navigateToProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Profile(
          currentUserId: widget.currentUserId,
          visitedUserId: widget.author.id,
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
        postId: item.id,
        currentUserId: widget.currentUserId,
        postSource: item.source,
        socialAuthorId:
            item.isUniversity ? null : item.authorId,
        universityId: item.universityId,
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
              child: CachedNetworkImage(
                imageUrl: item.image,
                memCacheWidth: 1080,
                memCacheHeight: 1920,
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 16,
            child: IconButton.filled(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }

  void _showLikersSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.58,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radiusXl),
              ),
            ),
            child: FutureBuilder<List<UserModel>>(
              future: DatabaseService.getPostLikers(
                source: item.source,
                postId: item.id,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                final likers = snapshot.data ?? const <UserModel>[];
                if (likers.isEmpty) {
                  return const Center(
                    child: Text(
                      'No likes yet',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }

                return Column(
                  children: [
                    Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(top: AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Liked by ${likers.length}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Divider(height: 0),
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: likers.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 0, color: AppColors.divider),
                        itemBuilder: (context, index) {
                          final user = likers[index];
                          return ListTile(
                            leading: UserAvatar(
                              imageUrl: user.profilePicture,
                              radius: 20,
                            ),
                            title: Text(
                              user.name.isNotEmpty ? user.name : 'User',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _onPostMenuSelected(String value) async {
    switch (value) {
      case 'edit':
        await _showEditPostSheet();
        break;
      case 'delete':
        await _confirmDeletePost();
        break;
      case 'share':
        _sharePost();
        break;
      case 'not_interested':
        await DatabaseService.addNotInterestedAuthor(
          currentUserId: widget.currentUserId,
          authorId: item.authorId,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('We will show fewer posts like this.')),
        );
        break;
      case 'block':
        await DatabaseService.addBlockedUser(
          currentUserId: widget.currentUserId,
          blockedUserId: item.authorId,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User blocked successfully.')),
        );
        break;
    }
  }

  void _sharePost() {
    final text = _displayText.trim();
    final title = text.isEmpty
        ? 'منشور'
        : (text.length > 90 ? '${text.substring(0, 90)}…' : text);

    showShareToChatSheet(
      context: context,
      currentUserId: widget.currentUserId,
      content: SharedPostPayload(
        postId: item.id,
        postTitle: title,
        postSender: widget.author.name,
        postImage: item.image,
        contentKind: item.isUniversity
            ? SharedContentKind.universityPost
            : SharedContentKind.socialPost,
        postAuthorId: item.authorId,
        universityId: item.universityId,
      ),
    );
  }

  Future<void> _confirmDeletePost() async {
    if (_isManagingPost) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف المنشور'),
        content: const Text('هل أنت متأكد من حذف هذا المنشور؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isManagingPost = true);
    try {
      await PostService.deletePost(item);
      if (!mounted) return;
      widget.onPostDeleted?.call(item.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف المنشور')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر حذف المنشور. حاول مرة أخرى.')),
      );
    } finally {
      if (mounted) setState(() => _isManagingPost = false);
    }
  }

  Future<void> _showEditPostSheet() async {
    if (_isManagingPost) return;

    final newText = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _EditPostSheet(initialText: _displayText),
    );

    if (newText == null || !mounted) return;
    if (newText == _displayText.trim()) return;

    setState(() => _isManagingPost = true);
    try {
      await PostService.updatePostText(item: item, text: newText);
      if (!mounted) return;
      setState(() {
        _localText = newText;
        _localIsEdited = true;
        _meta = _buildMeta();
        _textData = _buildTextData();
      });
      widget.onPostEdited?.call(item.id, newText);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث المنشور')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تحديث المنشور. حاول مرة أخرى.')),
      );
    } finally {
      if (mounted) setState(() => _isManagingPost = false);
    }
  }
}

class _EditPostSheet extends StatefulWidget {
  final String initialText;

  const _EditPostSheet({required this.initialText});

  @override
  State<_EditPostSheet> createState() => _EditPostSheetState();
}

class _EditPostSheetState extends State<_EditPostSheet> {
  static const int _maxPostLength = 550;

  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.pop(context, _controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                  ),
                ),
                Text(
                  'تعديل المنشور',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _controller,
                  autofocus: true,
                  maxLines: 6,
                  minLines: 3,
                  maxLength: _maxPostLength,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.45,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    hintText: 'عدّل محتوى منشورك...',
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusLg),
                      borderSide: BorderSide.none,
                    ),
                    counterStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'لا يمكن أن يكون المنشور فارغاً';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('إلغاء'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton(
                        onPressed: _save,
                        child: const Text('حفظ'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stateless card body so Flutter can diff the widget tree cheaply.
class _PostCard extends StatelessWidget {
  final TextTheme textTheme;
  final UserModel author;
  final String metaLine;
  final bool isUniversity;
  final _PostTextData textData;
  final String imageUrl;
  final bool isLiked;
  final int likesCount;
  final int commentsCount;
  final int viewsCount;
  final VoidCallback onToggleLike;
  final VoidCallback onShowComments;
  final VoidCallback onShowFullImage;
  final VoidCallback onNavigateToProfile;
  final String postId;
  final String currentUserId;
  final FeedItemSource postSource;
  final String? socialAuthorId;
  final String? universityId;
  final bool canViewLikers;
  final VoidCallback onShowLikers;
  final String currentViewerId;
  final String authorId;
  final ValueChanged<String> onMenuSelected;
  final bool isFollowingAuthor;
  final bool isFollowRequested;
  final bool isFollowLoading;
  final VoidCallback onFollowTap;
  final bool isSaved;
  final VoidCallback onToggleSave;
  final VoidCallback onShare;
  final bool useStaticMediaPlaceholder;

  const _PostCard({
    required this.textTheme,
    required this.author,
    required this.metaLine,
    required this.isUniversity,
    required this.textData,
    required this.imageUrl,
    required this.isLiked,
    required this.likesCount,
    required this.commentsCount,
    required this.viewsCount,
    required this.onToggleLike,
    required this.onShowComments,
    required this.onShowFullImage,
    required this.onNavigateToProfile,
    required this.postId,
    required this.currentUserId,
    required this.postSource,
    this.socialAuthorId,
    this.universityId,
    required this.canViewLikers,
    required this.onShowLikers,
    required this.currentViewerId,
    required this.authorId,
    required this.onMenuSelected,
    required this.isFollowingAuthor,
    required this.isFollowRequested,
    required this.isFollowLoading,
    required this.onFollowTap,
    required this.isSaved,
    required this.onToggleSave,
    required this.onShare,
    this.useStaticMediaPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.border, width: 0.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PostHeader(
              author: author,
              metaLine: metaLine,
              isUniversity: isUniversity,
              textTheme: textTheme,
              onNavigateToProfile: onNavigateToProfile,
              isOwnPost: currentViewerId == authorId,
              onMenuSelected: onMenuSelected,
              showFollowChip: currentViewerId != authorId && !isFollowingAuthor,
              isFollowRequested: isFollowRequested,
              isFollowLoading: isFollowLoading,
              onFollowTap: onFollowTap,
            ),
            _PostBody(textData: textData, textTheme: textTheme),
            if (imageUrl.isNotEmpty)
              _PostImage(
                imageUrl: imageUrl,
                onTap: onShowFullImage,
                useStaticPlaceholder: useStaticMediaPlaceholder,
              ),
            _PostActions(
              isLiked: isLiked,
              likesCount: likesCount,
              commentsCount: commentsCount,
              viewsCount: viewsCount,
              onToggleLike: onToggleLike,
              onShowComments: onShowComments,
              postId: postId,
              currentUserId: currentUserId,
              postSource: postSource,
              socialAuthorId: socialAuthorId,
              universityId: universityId,
              canViewLikers: canViewLikers,
              onShowLikers: onShowLikers,
              isSaved: isSaved,
              onToggleSave: onToggleSave,
              onShare: onShare,
            ),
          ],
        ),
      ),
    );
  }
}

class _PostHeader extends StatelessWidget {
  final UserModel author;
  final String metaLine;
  final bool isUniversity;
  final TextTheme textTheme;
  final VoidCallback onNavigateToProfile;
  final bool isOwnPost;
  final ValueChanged<String> onMenuSelected;
  final bool showFollowChip;
  final bool isFollowRequested;
  final bool isFollowLoading;
  final VoidCallback onFollowTap;

  const _PostHeader({
    required this.author,
    required this.metaLine,
    required this.isUniversity,
    required this.textTheme,
    required this.onNavigateToProfile,
    required this.isOwnPost,
    required this.onMenuSelected,
    required this.showFollowChip,
    required this.isFollowRequested,
    required this.isFollowLoading,
    required this.onFollowTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(
            imageUrl: author.profilePicture,
            radius: 20,
            onTap: onNavigateToProfile,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: GestureDetector(
                        onTap: onNavigateToProfile,
                        child: Text(
                          author.name,
                          style: textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (showFollowChip) ...[
                      const SizedBox(width: AppSpacing.sm),
                      GestureDetector(
                        onTap: isFollowLoading || isFollowRequested
                            ? null
                            : onFollowTap,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: isFollowLoading
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                )
                              : Text(
                                  isFollowRequested
                                      ? 'تم إرسال الطلب'
                                      : '+ Follow',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: isFollowRequested
                                        ? AppColors.textMuted
                                        : AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                        ),
                      ),
                    ],
                    if (isUniversity) ...[
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(
                        Icons.school_outlined,
                        size: 14,
                        color: AppColors.secondary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  metaLine,
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(
              isOwnPost ? Icons.more_vert : Icons.more_horiz,
              size: 20,
              color: AppColors.textMuted,
            ),
            onSelected: onMenuSelected,
            itemBuilder: (context) => [
              if (isOwnPost) ...[
                const PopupMenuItem<String>(
                  value: 'edit',
                  child: Text('تعديل المنشور ✏️'),
                ),
                const PopupMenuItem<String>(
                  value: 'delete',
                  child: Text('حذف المنشور 🗑️'),
                ),
              ] else ...[
                const PopupMenuItem<String>(
                  value: 'share',
                  child: Text('مشاركة'),
                ),
                const PopupMenuItem<String>(
                  value: 'not_interested',
                  child: Text('غير مهتم'),
                ),
                const PopupMenuItem<String>(
                  value: 'block',
                  child: Text('حظّر المستخدم'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PostBody extends StatelessWidget {
  final _PostTextData textData;
  final TextTheme textTheme;

  const _PostBody({required this.textData, required this.textTheme});

  Future<void> _openLink(BuildContext context, LinkableElement link) async {
    final uri = Uri.parse(link.url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open ${link.url}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (textData.text.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final isRtl = textData.direction == TextDirection.rtl;
    final bodyStyle = textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimary,
        ) ??
        const TextStyle(fontSize: 14, color: AppColors.textPrimary);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Align(
        alignment: isRtl ? Alignment.centerRight : Alignment.centerLeft,
        child: SizedBox(
          width: double.infinity,
          child: Directionality(
            textDirection: textData.direction,
            child: SelectableLinkify(
              text: textData.text,
              onOpen: (link) => _openLink(context, link),
              style: bodyStyle,
              linkStyle: const TextStyle(
                color: Colors.blue,
                decoration: TextDecoration.underline,
                fontWeight: FontWeight.bold,
              ),
              textAlign: isRtl ? TextAlign.right : TextAlign.left,
            ),
          ),
        ),
      ),
    );
  }
}

class _PostImage extends StatelessWidget {
  final String imageUrl;
  final VoidCallback onTap;
  final bool useStaticPlaceholder;

  const _PostImage({
    required this.imageUrl,
    required this.onTap,
    this.useStaticPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.md,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: GestureDetector(
          onTap: onTap,
          child: _AdaptiveCachedImage(
            imageUrl: imageUrl,
            useStaticPlaceholder: useStaticPlaceholder,
          ),
        ),
      ),
    );
  }
}

class _AdaptiveCachedImage extends StatefulWidget {
  final String imageUrl;
  final bool useStaticPlaceholder;

  const _AdaptiveCachedImage({
    required this.imageUrl,
    this.useStaticPlaceholder = false,
  });

  @override
  State<_AdaptiveCachedImage> createState() => _AdaptiveCachedImageState();
}

class _AdaptiveCachedImageState extends State<_AdaptiveCachedImage> {
  double? _aspectRatio;
  bool _isResolvingRatio = false;

  static const double _maxImageHeight = 460;
  static const double _minImageHeight = 140;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final ratio = _aspectRatio ?? 1;

        // Keep original ratio, but clamp the final rendered height so tall
        // images don't make the card excessively long.
        final naturalHeight = maxWidth / ratio;
        final clampedHeight =
            naturalHeight.clamp(_minImageHeight, _maxImageHeight);

        return Container(
          width: double.infinity,
          constraints: const BoxConstraints(
            maxHeight: _maxImageHeight,
            minHeight: _minImageHeight,
          ),
          height: clampedHeight,
          color: AppColors.surfaceVariant,
          child: CachedNetworkImage(
            imageUrl: widget.imageUrl,
            fit: BoxFit.contain,
            memCacheWidth: 400,
            memCacheHeight: 400,
            imageBuilder: (context, imageProvider) {
              _resolveImageRatioIfNeeded(imageProvider);
              return Image(
                image: imageProvider,
                fit: BoxFit.contain,
                width: double.infinity,
                height: double.infinity,
              );
            },
            placeholder: (context, url) => widget.useStaticPlaceholder
                ? const SizedBox.expand()
                : const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
            errorWidget: (context, url, error) => const Center(
              child: Icon(Icons.broken_image_outlined),
            ),
          ),
        );
      },
    );
  }

  void _resolveImageRatioIfNeeded(ImageProvider imageProvider) {
    if (_aspectRatio != null || _isResolvingRatio) return;
    _isResolvingRatio = true;
    final stream = imageProvider.resolve(const ImageConfiguration());
    late final ImageStreamListener listener;
    listener = ImageStreamListener((info, _) {
      stream.removeListener(listener);
      _isResolvingRatio = false;
      if (!mounted) return;
      final image = info.image;
      final ratio = image.width / image.height;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _aspectRatio = ratio == 0 ? 1 : ratio);
      });
    }, onError: (_, __) {
      stream.removeListener(listener);
      _isResolvingRatio = false;
    });
    stream.addListener(listener);
  }
}

class _PostActions extends StatelessWidget {
  final bool isLiked;
  final int likesCount;
  final int commentsCount;
  final int viewsCount;
  final VoidCallback onToggleLike;
  final VoidCallback onShowComments;
  final String postId;
  final String currentUserId;
  final FeedItemSource postSource;
  final String? socialAuthorId;
  final String? universityId;
  final bool canViewLikers;
  final VoidCallback onShowLikers;
  final bool isSaved;
  final VoidCallback onToggleSave;
  final VoidCallback onShare;

  const _PostActions({
    required this.isLiked,
    required this.likesCount,
    required this.commentsCount,
    required this.viewsCount,
    required this.onToggleLike,
    required this.onShowComments,
    required this.postId,
    required this.currentUserId,
    required this.postSource,
    this.socialAuthorId,
    this.universityId,
    required this.canViewLikers,
    required this.onShowLikers,
    required this.isSaved,
    required this.onToggleSave,
    required this.onShare,
  });

  int _safeCount(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '0') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.compact();
    String formatCount(dynamic value) {
      final safe = _safeCount(value);
      if (safe <= 0) return '0';
      return formatter.format(safe);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: PostActionRow(
        showTopBorder: false,
        likeButton: PostActionButton(
          icon: isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: isLiked ? AppColors.like : AppColors.textSecondary,
          label: formatCount(likesCount),
          alwaysShowLabel: true,
          isActive: isLiked,
          onTap: onToggleLike,
          onLongPress: canViewLikers ? onShowLikers : null,
        ),
        commentButton: PostActionButton(
          icon: Icons.chat_bubble_outline_rounded,
          color: AppColors.textSecondary,
          label: formatCount(commentsCount),
          alwaysShowLabel: true,
          onTap: onShowComments,
        ),
        viewsButton: PostActionButton(
          icon: Icons.visibility_outlined,
          color: AppColors.textSecondary,
          label: formatCount(viewsCount),
          alwaysShowLabel: true,
        ),
        repostButton: PostActionButton(
          icon: isSaved
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          color: isSaved ? AppColors.primary : AppColors.textSecondary,
          label: '',
          isActive: isSaved,
          onTap: onToggleSave,
        ),
        shareButton: PostActionButton(
          icon: Icons.send_rounded,
          color: AppColors.textSecondary,
          label: '',
          onTap: onShare,
        ),
      ),
    );
  }
}