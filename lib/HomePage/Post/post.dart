import 'package:campushub/HomePage/Chat/chats_inbox_page.dart';
import 'package:campushub/HomePage/Post/PostContainer.dart';
import 'package:campushub/HomePage/Post/add_post.dart';
import 'package:campushub/HomePage/Post/search.dart';
import 'package:campushub/HomePage/man/NavBar.dart';
import 'package:campushub/HomePage/upload_pdf/add_file.dart';
import 'package:campushub/ai/ai_gem.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/post_engagement_service.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/for_you_feed_service.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/add_university.dart';

class _FeedState {
  List<FeedItem> items = [];
  DocumentSnapshot? lastDocument;
  ForYouFeedCursor? forYouCursor;
  bool hasMore = true;
  bool isLoading = false;
  bool isLoadingMore = false;
}

class PostPage extends StatefulWidget {
  final String currentUserId;
  const PostPage({super.key, required this.currentUserId});

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  int selectedIndex = 0;
  String userName = 'Guest';
  String email = 'Guest';

  final _forYouFeed = _FeedState();
  final _followingFeed = _FeedState();
  final _authorCache = <String, UserModel>{};
  final _universityNameCache = <String, String>{};
  Set<String> _blockedAuthorIds = {};
  Set<String> _notInterestedAuthorIds = {};

  final _forYouScrollController = ScrollController();
  final _followingScrollController = ScrollController();
  bool _isFabVisible = true;

  _FeedState get _activeFeed =>
      selectedIndex == 0 ? _forYouFeed : _followingFeed;

  ScrollController get _activeScrollController => selectedIndex == 0
      ? _forYouScrollController
      : _followingScrollController;

  @override
  void initState() {
    super.initState();
    _initializeFeed();
    _getUserDetails();
    _forYouScrollController.addListener(_onScroll);
    _followingScrollController.addListener(_onScroll);
  }

  Future<void> _initializeFeed() async {
    await _loadFeedVisibilityPreferences();
    await Future.wait([
      _loadInitialFeed(isForYou: true),
      _loadInitialFeed(isForYou: false),
    ]);
  }

  Future<void> _loadFeedVisibilityPreferences() async {
    final prefs = await DatabaseService.getFeedVisibilityPreferences(
      widget.currentUserId,
    );
    _blockedAuthorIds = prefs.blockedUsers;
    _notInterestedAuthorIds = prefs.notInterestedAuthors;
  }

  List<FeedItem> _applyVisibilityPreferences(List<FeedItem> items) {
    return items.where((item) {
      if (_blockedAuthorIds.contains(item.authorId)) return false;
      if (_notInterestedAuthorIds.contains(item.authorId)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  void dispose() {
    _forYouScrollController.dispose();
    _followingScrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final controller = _activeScrollController;

    if (controller.hasClients) {
      final direction = controller.position.userScrollDirection;
      if (direction == ScrollDirection.reverse) {
        if (_isFabVisible) setState(() => _isFabVisible = false);
      } else if (direction == ScrollDirection.forward) {
        if (!_isFabVisible) setState(() => _isFabVisible = true);
      }
    }

    final feed = _activeFeed;

    if (!controller.hasClients || feed.isLoadingMore || !feed.hasMore) return;
    if (controller.position.userScrollDirection != ScrollDirection.reverse) {
      return;
    }

    if (controller.position.pixels >=
        controller.position.maxScrollExtent - 240) {
      _loadMoreFeed(isForYou: selectedIndex == 0);
    }
  }

  Future<void> _loadAuthorsForItems(List<FeedItem> items) async {
    final uncachedAuthorIds = items
        .map((item) => item.authorId)
        .where((id) => !_authorCache.containsKey(id))
        .toSet();

    if (uncachedAuthorIds.isNotEmpty) {
      await Future.wait(
        uncachedAuthorIds.map((id) async {
          final doc = await usersRef.doc(id).get();
          if (doc.exists) {
            _authorCache[id] = UserModel.fromDoc(doc);
          }
        }),
      );
    }

    final uncachedUniversityIds = items
        .where((item) => item.universityId != null)
        .map((item) => item.universityId!)
        .where((id) => !_universityNameCache.containsKey(id))
        .toSet();

    if (uncachedUniversityIds.isNotEmpty) {
      await Future.wait(
        uncachedUniversityIds.map((id) async {
          final university = await DatabaseService.getUniversityById(id);
          if (university != null) {
            _universityNameCache[id] = university.universityName;
          }
        }),
      );
    }
  }

  Future<void> _loadInitialFeed({required bool isForYou}) async {
    final feed = isForYou ? _forYouFeed : _followingFeed;
    if (feed.isLoading) return;

    setState(() => feed.isLoading = true);

    if (isForYou) {
      final result = await ForYouFeedService.fetchPage(
        blockedAuthorIds: _blockedAuthorIds,
        notInterestedAuthorIds: _notInterestedAuthorIds,
      );
      await _loadAuthorsForItems(result.items);

      if (mounted) {
        setState(() {
          feed.items = result.items;
          feed.forYouCursor = result.cursor;
          feed.hasMore = result.hasMore;
          feed.isLoading = false;
        });
      }
    } else {
      final result = await DatabaseService.getHomePostsFollowingPaginated(
        widget.currentUserId,
      );
      final items = _applyVisibilityPreferences(
        result.items.map(FeedItem.fromSocial).toList(),
      );
      await _loadAuthorsForItems(items);

      if (mounted) {
        setState(() {
          feed.items = items;
          feed.lastDocument = result.lastDocument;
          feed.hasMore = result.hasMore;
          feed.isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMoreFeed({required bool isForYou}) async {
    final feed = isForYou ? _forYouFeed : _followingFeed;
    if (feed.isLoadingMore || !feed.hasMore) return;

    if (!isForYou && feed.lastDocument == null && feed.items.isNotEmpty) return;

    setState(() => feed.isLoadingMore = true);

    if (isForYou) {
      final result = await ForYouFeedService.fetchPage(
        cursor: feed.forYouCursor,
        blockedAuthorIds: _blockedAuthorIds,
        notInterestedAuthorIds: _notInterestedAuthorIds,
      );
      await _loadAuthorsForItems(result.items);

      if (mounted) {
        setState(() {
          feed.items.addAll(result.items);
          feed.forYouCursor = result.cursor;
          feed.hasMore = result.hasMore;
          feed.isLoadingMore = false;
        });
      }
    } else {
      final result = await DatabaseService.getHomePostsFollowingPaginated(
        widget.currentUserId,
        startAfter: feed.lastDocument,
      );
      final items = _applyVisibilityPreferences(
        result.items.map(FeedItem.fromSocial).toList(),
      );
      await _loadAuthorsForItems(items);

      if (mounted) {
        setState(() {
          feed.items.addAll(items);
          feed.lastDocument = result.lastDocument;
          feed.hasMore = result.hasMore;
          feed.isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _refreshActiveFeed() async {
    final isForYou = selectedIndex == 0;
    final feed = _activeFeed;
    await _loadFeedVisibilityPreferences();

    feed.items.clear();
    feed.lastDocument = null;
    feed.forYouCursor = null;
    feed.hasMore = true;
    await _loadInitialFeed(isForYou: isForYou);
  }

  Future<void> _getUserDetails() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (userDoc.exists && mounted) {
      setState(() {
        userName = userDoc['name'] ?? 'Guest';
        email = user.email ?? 'Guest';
      });
    }
  }

  String? _universityNameFor(FeedItem item) {
    if (item.universityId != null) {
      return _universityNameCache[item.universityId!];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: Navbar(
        username: userName,
        email: email,
        currentUserId: widget.currentUserId,
        visitedUserId: widget.currentUserId,
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              elevation: 0,
              floating: true,
              snap: true,
              backgroundColor: AppColors.surface,
              // title: GestureDetector(
              //   onTap: () => Navigator.push(
              //     context,
              //     MaterialPageRoute(builder: (context) => Chatbot()),
              //   ),
              //   child: Image.asset('image/ai.png', height: 28),
              // ),
              actions: [
                // IconButton(
                //   onPressed: () => Navigator.push(
                //     context,
                //     MaterialPageRoute(
                //       builder: (context) => ChatsInboxPage(
                //         currentUserId: widget.currentUserId,
                //       ),
                //     ),
                //   ),
                //   icon: const Icon(Icons.chat_bubble_outline_rounded),
                // ),
                IconButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          Search(currentUserId: widget.currentUserId),
                    ),
                  ),
                  icon: const Icon(Icons.search_rounded),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: _buildTabBar(),
              ),
            ),
          ];
        },
        body: StreamBuilder<Set<String>>(
          stream: PostEngagementService.watchSavedPostIds(widget.currentUserId),
          builder: (context, savedSnapshot) {
            final savedPostIds = savedSnapshot.data ?? const <String>{};

            return IndexedStack(
              index: selectedIndex,
              children: [
                _buildFeedList(
                  feed: _forYouFeed,
                  scrollController: _forYouScrollController,
                  emptyTitle: 'Nothing here yet',
                  emptySubtitle:
                      'Posts from students and universities will appear here.',
                  savedPostIds: savedPostIds,
                ),
                _buildFeedList(
                  feed: _followingFeed,
                  scrollController: _followingScrollController,
                  emptyTitle: 'Your feed is empty',
                  emptySubtitle: 'Follow classmates to see their latest posts.',
                  savedPostIds: savedPostIds,
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: AnimatedScale(
        scale: _isFabVisible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: IgnorePointer(
          ignoring: !_isFabVisible,
          child: _buildSpeedDial(),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          _buildTabItem('For You', 0, Icons.explore_outlined),
          _buildTabItem('Following', 1, Icons.people_outline_rounded),
        ],
      ),
    );
  }

  Widget _buildTabItem(String title, int index, IconData icon) {
    final isSelected = selectedIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (selectedIndex == index) return;
          setState(() {
            selectedIndex = index;
            _isFabVisible = true;
          });
        },
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryLight : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontSize: 15,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedList({
    required _FeedState feed,
    required ScrollController scrollController,
    required String emptyTitle,
    required String emptySubtitle,
    required Set<String> savedPostIds,
  }) {
    if (feed.isLoading && feed.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (feed.items.isEmpty) {
      return _buildEmptyState(
        emptyTitle,
        emptySubtitle,
        scrollController: scrollController,
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshActiveFeed,
      color: AppColors.primary,
      child: ListView.builder(
        controller: scrollController,
        primary: false,
        shrinkWrap: false,
        addAutomaticKeepAlives: true,
        addRepaintBoundaries: true,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: 96),
        itemCount: feed.items.length + (feed.isLoadingMore ? 1 : 0),
        findChildIndexCallback: (key) {
          if (key is! ValueKey<String>) return null;
          final postId = key.value.replaceFirst('post_', '');
          final index = feed.items.indexWhere((item) => item.id == postId);
          return index == -1 ? null : index;
        },
        itemBuilder: (context, index) {
          if (index >= feed.items.length) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final item = feed.items[index];
          final author = _authorCache[item.authorId];

          if (author == null) {
            return const SizedBox(height: 120);
          }

          return KeyedSubtree(
            key: ValueKey('post_${item.id}'),
            child: PostContainer(
              item: item,
              author: author,
              currentUserId: widget.currentUserId,
              universityName: _universityNameFor(item),
              savedPostIds: savedPostIds,
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(
    String title,
    String subtitle, {
    required ScrollController scrollController,
  }) {
    return ListView(
      controller: scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.dynamic_feed_rounded,
                  size: 48,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedDial() {
    return SpeedDial(
      icon: Icons.add,
      activeIcon: Icons.close,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      overlayColor: Colors.black,
      overlayOpacity: 0.25,
      buttonSize: const Size(56, 56),
      shape: const CircleBorder(),
      children: [
        SpeedDialChild(
          child: const Icon(Icons.edit_note_rounded, color: AppColors.primary),
          label: 'Post',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddPost(currentUserId: widget.currentUserId),
            ),
          ),
        ),
        SpeedDialChild(
          child: const Icon(Icons.menu_book_rounded, color: AppColors.warning),
          label: 'Add Books',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddFile(currentUserId: widget.currentUserId),
            ),
          ),
        ),
        SpeedDialChild(
          child: const Icon(
            Icons.account_balance_rounded,
            color: AppColors.success,
          ),
          label: 'University',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  AddUniversity(currentUserId: widget.currentUserId),
            ),
          ),
        ),
      ],
    );
  }
}
