import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/Post/PostContainer.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/PostService.dart';
import 'package:campushub/service/post_engagement_service.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/Post.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:campushub/profile/edit_profile.dart';
import 'package:campushub/profile/profile_settings.dart';
import 'package:campushub/HomePage/Chat/chat_room_page.dart';
import 'package:campushub/service/chat_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

final RegExp _profileUrlPattern = RegExp(
  r'(https?://|www\.|youtube\.com|youtu\.be|meet\.google\.com)',
  caseSensitive: false,
);

bool profilePostHasMedia(FeedItem item) => item.image.isNotEmpty;

bool profilePostHasLink(FeedItem item) {
  if (_profileUrlPattern.hasMatch(item.text)) return true;
  return false;
}

String _profileOptionalField(
  DocumentSnapshot doc,
  List<String> keys,
) {
  final data = doc.data() as Map<String, dynamic>? ?? {};
  for (final key in keys) {
    final value = data[key];
    if (value != null && value.toString().trim().isNotEmpty) {
      return value.toString().trim();
    }
  }
  return '';
}

class Profile extends StatefulWidget {
  final String currentUserId;
  final String visitedUserId;

  const Profile({
    super.key,
    required this.currentUserId,
    required this.visitedUserId,
  });

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  int _followersCount = 0;
  int _followingCount = 0;
  bool _isFollowing = false;
  bool _isFollowRequested = false;

  List<Post> _socialPosts = [];
  List<PostUniversity> _universityPosts = [];
  bool _loadingPosts = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    getFollowesCount();
    getFollowingCount();
    setupFollowState();
    await getAllPost();
  }

  Future<void> getFollowesCount() async {
    final count = await DatabaseService.followersNum(widget.visitedUserId);
    if (mounted) setState(() => _followersCount = count);
  }

  Future<void> getFollowingCount() async {
    final count = await DatabaseService.followingNum(widget.visitedUserId);
    if (mounted) setState(() => _followingCount = count);
  }

  Future<void> setupFollowState() async {
    final following = await DatabaseService.isFollowingUser(
      widget.currentUserId,
      widget.visitedUserId,
    );
    final requested = await DatabaseService.hasPendingFollowRequest(
      widget.currentUserId,
      widget.visitedUserId,
    );
    if (mounted) {
      setState(() {
        _isFollowing = following;
        _isFollowRequested = requested && !following;
      });
    }
  }

  Future<void> getAllPost() async {
    if (mounted) setState(() => _loadingPosts = true);

    final universityInfo =
        await DatabaseService.getUserUniversity(widget.visitedUserId);
    final universityId = universityInfo['universityId'] ?? '';

    final results = await Future.wait([
      DatabaseService.getUserPosts(widget.visitedUserId),
      DatabaseService.getUserUniversityPosts(
        widget.visitedUserId,
        universityId,
      ),
    ]);

    if (mounted) {
      setState(() {
        _socialPosts = results[0] as List<Post>;
        _universityPosts = results[1] as List<PostUniversity>;
        _loadingPosts = false;
      });
    }
  }

  List<FeedItem> get _socialFeedItems =>
      _socialPosts.map(FeedItem.fromSocial).toList();

  List<FeedItem> get _universityFeedItems =>
      _universityPosts.map(FeedItem.fromUniversity).toList();

  List<FeedItem> get _combinedFeedItems {
    final items = [..._socialFeedItems, ..._universityFeedItems];
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  List<FeedItem> get _mediaFeedItems =>
      _combinedFeedItems.where(profilePostHasMedia).toList();

  List<FeedItem> get _linkFeedItems =>
      _combinedFeedItems.where(profilePostHasLink).toList();

  void _onProfilePostDeleted(String postId) {
    setState(() {
      _socialPosts.removeWhere((post) => post.id == postId);
      _universityPosts.removeWhere((post) => post.id == postId);
    });
  }

  void _onProfilePostEdited(String postId, String newText) {
    setState(() {
      for (final post in _socialPosts) {
        if (post.id == postId) {
          post.text = newText;
          post.isEdited = true;
          post.isRtlText = PostService.isRtlText(newText);
        }
      }
      for (final post in _universityPosts) {
        if (post.id == postId) {
          post.text = newText;
          post.isEdited = true;
          post.isRtlText = PostService.isRtlText(newText);
        }
      }
    });
  }

  Future<void> followOrUnFollow() async {
    if (_isFollowing) {
      await DatabaseService.unFollowUser(
        widget.currentUserId,
        widget.visitedUserId,
      );
      if (mounted) {
        setState(() {
          _isFollowing = false;
          _isFollowRequested = false;
          _followersCount--;
        });
      }
      return;
    }

    if (_isFollowRequested) return;

    final outcome = await DatabaseService.followUser(
      widget.currentUserId,
      widget.visitedUserId,
    );

    if (!mounted) return;

    setState(() {
      if (outcome == FollowOutcome.followed) {
        _isFollowing = true;
        _isFollowRequested = false;
        _followersCount++;
      } else if (outcome == FollowOutcome.requested ||
          outcome == FollowOutcome.alreadyRequested) {
        _isFollowRequested = true;
      }
    });
  }

  Future<void> _openChatWithUser(UserModel user) async {
    try {
      final chatId = await ChatService.getOrCreateChat(
        currentUserId: widget.currentUserId,
        otherUserId: user.id,
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatRoomPage(
            chatId: chatId,
            currentUserId: widget.currentUserId,
            otherUser: user,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح المحادثة')),
      );
    }
  }

  String get _followButtonLabel {
    if (_isFollowing) return 'Following';
    if (_isFollowRequested) return 'تم إرسال الطلب';
    return 'Follow';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: FutureBuilder<DocumentSnapshot>(
        future: usersRef.doc(widget.visitedUserId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('حدث خطأ ما'));
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('المستخدم غير موجود'));
          }

          final userModel = UserModel.fromDoc(snapshot.data!);
          final userDoc = snapshot.data!;
          final majorLabel = _profileOptionalField(
            userDoc,
            const ['major', 'major_n', 'department', 'majorName'],
          );

          return DefaultTabController(
            length: 4,
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                final overlapHandle =
                    NestedScrollView.sliverOverlapAbsorberHandleFor(context);

                return [
                  SliverToBoxAdapter(
                    child: _buildProfileHeader(
                      userModel,
                      majorLabel: majorLabel,
                    ),
                  ),
                  SliverOverlapAbsorber(
                    handle: overlapHandle,
                    sliver: SliverPersistentHeader(
                      pinned: true,
                      delegate: _ProfileTabBarDelegate(
                        TabBar(
                          isScrollable: true,
                          tabAlignment: TabAlignment.center,
                          padding: EdgeInsets.zero,
                          labelPadding: const EdgeInsets.symmetric(horizontal: 16.0, ),
                          indicatorSize: TabBarIndicatorSize.label,
                          indicatorWeight: 2,
                          splashFactory: NoSplash.splashFactory,
                          overlayColor: WidgetStateProperty.all(
                            Colors.transparent,
                          ),
                          labelColor: AppColors.textPrimary,
                          unselectedLabelColor: AppColors.textMuted,
                          indicatorColor: AppColors.primary,
                          dividerColor: Colors.transparent,
                          labelStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          unselectedLabelStyle: const TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                          tabs: const [
                            Tab(
                              icon: Icon(Icons.article_outlined, size: 25),
                              text: 'المنشورات',
                            ),
                            Tab(
                              icon: Icon(Icons.school_outlined, size: 25),
                              text: 'جامعتي',
                            ),
                            Tab(
                              icon: Icon(Icons.image_outlined, size: 25),
                              text: 'الوسائط',
                            ),
                            Tab(
                              icon: Icon(Icons.link_rounded, size: 25),
                              text: 'الروابط',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ];
              },
              body: StreamBuilder<Set<String>>(
                stream: PostEngagementService.watchSavedPostIds(
                  widget.currentUserId,
                ),
                builder: (context, savedSnapshot) {
                  final savedPostIds =
                      savedSnapshot.data ?? const <String>{};

                  return TabBarView(
                    children: [
                      _ProfilePostList(
                        key: const PageStorageKey<String>('profile_posts'),
                        items: _socialFeedItems,
                        author: userModel,
                        currentUserId: widget.currentUserId,
                        loading: _loadingPosts,
                        emptyMessage: 'لا توجد منشورات بعد',
                        savedPostIds: savedPostIds,
                        onPostDeleted: _onProfilePostDeleted,
                        onPostEdited: _onProfilePostEdited,
                      ),
                      _ProfilePostList(
                        key: const PageStorageKey<String>('profile_university'),
                        items: _universityFeedItems,
                        author: userModel,
                        currentUserId: widget.currentUserId,
                        loading: _loadingPosts,
                        emptyMessage: 'لا توجد منشورات جامعية بعد',
                        savedPostIds: savedPostIds,
                        onPostDeleted: _onProfilePostDeleted,
                        onPostEdited: _onProfilePostEdited,
                      ),
                      _ProfilePostList(
                        key: const PageStorageKey<String>('profile_media'),
                        items: _mediaFeedItems,
                        author: userModel,
                        currentUserId: widget.currentUserId,
                        loading: _loadingPosts,
                        emptyMessage: 'لا توجد وسائط مرفقة',
                        savedPostIds: savedPostIds,
                        onPostDeleted: _onProfilePostDeleted,
                        onPostEdited: _onProfilePostEdited,
                      ),
                      _ProfilePostList(
                        key: const PageStorageKey<String>('profile_links'),
                        items: _linkFeedItems,
                        author: userModel,
                        currentUserId: widget.currentUserId,
                        loading: _loadingPosts,
                        emptyMessage: 'لا توجد روابط مشاركة',
                        savedPostIds: savedPostIds,
                        onPostDeleted: _onProfilePostDeleted,
                        onPostEdited: _onProfilePostEdited,
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(
    UserModel user, {
    required String majorLabel,
  }) {
    final totalPosts = _socialPosts.length + _universityPosts.length;
    final isMe = widget.currentUserId == widget.visitedUserId;
    final textTheme = Theme.of(context).textTheme;

    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProfileTopBar(user, isMe),
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildAvatar(user),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _statItem('Posts', totalPosts),
                        _statItem('Followers', _followersCount),
                        _statItem('Following', _followingCount),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                user.name,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              if (user.university_n.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                _infoRow(
                  icon: Icons.school_outlined,
                  label: user.university_n,
                ),
              ],
              if (majorLabel.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                _infoRow(
                  icon: Icons.menu_book_outlined,
                  label: majorLabel,
                ),
              ],
              if (user.bio.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Text(
                    user.bio,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.55,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              _buildActionButtons(user),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileTopBar(UserModel user, bool isMe) {
    return Row(
      children: [
        _circleIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: () => Navigator.pop(context),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            user.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _circleIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(icon, size: 18, color: AppColors.textPrimary),
        ),
      ),
    );
  }

  Widget _buildAvatar(UserModel user) {
    const double avatarRadius = 44;

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.secondary,
            AppColors.accent,
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.background,
        ),
        child: CircleAvatar(
          radius: avatarRadius,
          backgroundColor: AppColors.surfaceVariant,
          backgroundImage: user.profilePicture.isEmpty
              ? const AssetImage('image/profileim.png') as ImageProvider
              : CachedNetworkImageProvider(user.profilePicture),
        ),
      ),
    );
  }

  Widget _infoRow({required IconData icon, required String label}) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.textMuted),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statItem(String label, int count) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(UserModel user) {
    final isMe = widget.currentUserId == widget.visitedUserId;

    if (isMe) {
      return Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EditProfile(user: user),
                ),
              ).then((_) {
                if (mounted) setState(() {});
              }),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Edit Profile',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfileSettings(
                    currentUserId: widget.currentUserId,
                  ),
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Settings',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: _isFollowRequested ? null : followOrUnFollow,
            style: FilledButton.styleFrom(
              backgroundColor: _isFollowing || _isFollowRequested
                  ? AppColors.surfaceVariant
                  : AppColors.primary,
              foregroundColor: _isFollowing || _isFollowRequested
                  ? AppColors.textPrimary
                  : Colors.white,
              disabledBackgroundColor: AppColors.surfaceVariant,
              disabledForegroundColor: AppColors.textSecondary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: _isFollowing || _isFollowRequested
                    ? const BorderSide(color: AppColors.border)
                    : BorderSide.none,
              ),
            ),
            child: Text(
              _followButtonLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: OutlinedButton(
            onPressed: () => _openChatWithUser(user),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Icon(Icons.mail_outline_rounded, size: 20),
          ),
        ),
      ],
    );
  }
}

class _ProfilePostList extends StatelessWidget {
  final List<FeedItem> items;
  final UserModel author;
  final String currentUserId;
  final bool loading;
  final String emptyMessage;
  final Set<String> savedPostIds;
  final ValueChanged<String>? onPostDeleted;
  final void Function(String postId, String newText)? onPostEdited;

  const _ProfilePostList({
    super.key,
    required this.items,
    required this.author,
    required this.currentUserId,
    required this.loading,
    required this.emptyMessage,
    required this.savedPostIds,
    this.onPostDeleted,
    this.onPostEdited,
  });

  @override
  Widget build(BuildContext context) {
    final overlapHandle =
        NestedScrollView.sliverOverlapAbsorberHandleFor(context);

    if (loading) {
      return CustomScrollView(
        slivers: [
          SliverOverlapInjector(handle: overlapHandle),
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }

    if (items.isEmpty) {
      return CustomScrollView(
        slivers: [
          SliverOverlapInjector(handle: overlapHandle),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxxl),
                child: Text(
                  emptyMessage,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 15,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      slivers: [
        SliverOverlapInjector(handle: overlapHandle),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.xl,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: PostContainer(
                    author: author,
                    item: items[index],
                    currentUserId: currentUserId,
                    universityName: author.university_n,
                    savedPostIds: savedPostIds,
                    onPostDeleted: onPostDeleted,
                    onPostEdited: onPostEdited,
                  ),
                );
              },
              childCount: items.length,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _ProfileTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(
          bottom: BorderSide(
            color: AppColors.border.withValues(alpha: 0.7),
          ),
        ),
        boxShadow: overlapsContent
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _ProfileTabBarDelegate oldDelegate) {
    return tabBar != oldDelegate.tabBar;
  }
}
