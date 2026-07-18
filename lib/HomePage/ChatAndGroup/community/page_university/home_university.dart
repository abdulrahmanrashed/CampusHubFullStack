import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/add/main_add_unv.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/announcements_container.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/filesContainer.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/majorContainer.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/postContainerUniversity.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/frankly_ContainerUniversity.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/rating_container.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/university_follow_controller.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/widgets/university_page_widgets.dart';
import 'package:campushub/core/widgets/university_follow_button.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/Frankly.dart';
import 'package:campushub/service/model/Major.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:campushub/service/model/University.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeUniversity extends StatefulWidget {
  /// Tab index for التقييم (ratings).
  static const int ratingsTabIndex = 5;

  final String currentUserId;
  final String idUniversity;
  final int initialTabIndex;
  final String? focusProfessorName;

  const HomeUniversity({
    super.key,
    required this.currentUserId,
    required this.idUniversity,
    this.initialTabIndex = 0,
    this.focusProfessorName,
  });

  @override
  State<HomeUniversity> createState() => _HomeUniversityState();
}

class _HomeUniversityState extends State<HomeUniversity> {
  late final UniversityFollowController followController;

  University? university;
  List<PostUniversity> _posts = [];
  List<Frankly> _frankly = [];
  List<Major> _majors = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    followController = Get.put(
      UniversityFollowController(
        currentUserId: widget.currentUserId,
        universityId: widget.idUniversity,
      ),
      tag: '${widget.currentUserId}_${widget.idUniversity}',
    );
    _fetchData();
  }

  @override
  void dispose() {
    Get.delete<UniversityFollowController>(
      tag: '${widget.currentUserId}_${widget.idUniversity}',
    );
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      university = await DatabaseService.getUniversityById(widget.idUniversity);
      _posts = await DatabaseService.getPostUniversity(widget.idUniversity);
      _frankly = await DatabaseService.getFranklyUniversity(widget.idUniversity);
      _majors = await DatabaseService.getMajorUniversity(widget.idUniversity);
    } catch (e) {
      debugPrint('Data error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || university == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return DefaultTabController(
      length: 6,
      initialIndex: widget.initialTabIndex.clamp(0, 5),
      child: Scaffold(
        backgroundColor: AppColors.background,
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppColors.primary,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MainAddUnv(
                currentUserId: widget.currentUserId,
                idUniversity: widget.idUniversity,
                universityName: university?.universityName,
                canContribute: followController.isPrimary,
              ),
            ),
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white),
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                expandedHeight: 260,
                pinned: true,
                backgroundColor: AppColors.primary,
                flexibleSpace: FlexibleSpaceBar(
                  centerTitle: true,
                  title: innerBoxIsScrolled
                      ? Text(
                          university!.universityName,
                          style: const TextStyle(fontSize: 16),
                        )
                      : null,
                  background: _buildHeaderBackground(),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverTabDelegate(
                  child: Container(
                    color: AppColors.surface,
                    child: const TabBar(
                      isScrollable: true,
                      labelColor: AppColors.primary,
                      unselectedLabelColor: AppColors.textSecondary,
                      indicatorColor: AppColors.primary,
                      tabs: [
                        Tab(text: 'أخبار الكلية'),
                        Tab(text: 'المنشورات'),
                        Tab(text: 'صراحة'),
                        Tab(text: 'الملفات'),
                        Tab(text: 'التخصصات'),
                        Tab(text: 'التقييم'),
                      ],
                    ),
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
            children: [
              UniversityAnnouncementsList(
                universityId: widget.idUniversity,
                currentUserId: widget.currentUserId,
              ),
              _buildListTab(
                items: _posts,
                emptyIcon: Icons.article_outlined,
                emptyTitle: 'لا توجد منشورات بعد',
                emptySubtitle: 'كن أول من يشارك شيئاً مع زملائك',
                itemBuilder: (data) => PostContainerUniversity(
                  post: data as PostUniversity,
                  currentUserId: widget.currentUserId,
                ),
              ),
              _buildListTab(
                items: _frankly,
                emptyIcon: Icons.auto_awesome_outlined,
                emptyTitle: 'لا توجد رسائل صراحة',
                emptySubtitle: 'شارك رسالة مجهولة مع جامعتك',
                itemBuilder: (data) => FranklyContaineruniversity(
                  post: data as Frankly,
                  currentUserId: widget.currentUserId,
                ),
              ),
              Filescontainer(universityId: widget.idUniversity),
              _buildListTab(
                items: _majors,
                emptyIcon: Icons.school_outlined,
                emptyTitle: 'لا توجد تخصصات',
                emptySubtitle: 'أضف تخصصك لمساعدة الطلاب الآخرين',
                itemBuilder: (data) => Majorcontainer(major: data as Major),
              ),
              ProfessorRatingsList(
                universityId: widget.idUniversity,
                currentUserId: widget.currentUserId,
                focusProfessorName: widget.focusProfessorName,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 36),
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: CachedNetworkImage(
                imageUrl: university!.universityPicture,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  width: 80,
                  height: 80,
                  color: Colors.white.withValues(alpha: 0.15),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                ),
                errorWidget: (_, __, ___) => Container(
                  width: 80,
                  height: 80,
                  color: Colors.white.withValues(alpha: 0.15),
                  child: const Icon(Icons.school_rounded, color: Colors.white, size: 36),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  university!.universityName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Obx(() {
                if (!followController.isPrimary) {
                  return const SizedBox.shrink();
                }
                return const Padding(
                  padding: EdgeInsets.only(left: AppSpacing.sm),
                  child: MyCampusBadge(onDarkBackground: true),
                );
              }),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            university!.location,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _stat('المتابعين', '1.2k'),
              const SizedBox(width: AppSpacing.xxl),
              _stat('المنشورات', _posts.length.toString()),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Obx(
            () => UniversityFollowButton(
              isPrimary: followController.isPrimary,
              isFollowing: followController.isFollowing.value,
              isLoading: followController.isLoading.value ||
                  followController.isTogglingFollow.value,
              onDarkBackground: true,
              onTap: followController.toggleFollow,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String title, String count) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildListTab({
    required List items,
    required Widget Function(dynamic) itemBuilder,
    required IconData emptyIcon,
    required String emptyTitle,
    String? emptySubtitle,
  }) {
    if (items.isEmpty) {
      return UniversityEmptyState(
        icon: emptyIcon,
        title: emptyTitle,
        subtitle: emptySubtitle,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: items.length,
      itemBuilder: (context, index) => itemBuilder(items[index]),
    );
  }
}

class _SliverTabDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  _SliverTabDelegate({required this.child});

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(_SliverTabDelegate oldDelegate) => false;
}
