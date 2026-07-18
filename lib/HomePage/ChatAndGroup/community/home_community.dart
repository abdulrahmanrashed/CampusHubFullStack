import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/community_controller.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/first_select_university.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/home_university.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/postContainerUniversity.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/model/University.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeCom extends StatefulWidget {
  final String currentUserId;
  const HomeCom({super.key, required this.currentUserId});

  @override
  State<HomeCom> createState() => _HomeComState();
}

class _HomeComState extends State<HomeCom> {
  late final CommunityController controller;
  bool _dialogShown = false;

  @override
  void initState() {
    super.initState();
    controller = Get.put(
      CommunityController(currentUserId: widget.currentUserId),
      tag: widget.currentUserId,
    );

    ever(controller.isInitializing, (loading) {
      if (loading == false && !controller.hasUniversity && !_dialogShown) {
        _dialogShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showUniversitySelectionDialog();
        });
      }
    });
  }

  @override
  void dispose() {
    Get.delete<CommunityController>(tag: widget.currentUserId);
    super.dispose();
  }

  Future<void> _showUniversitySelectionDialog() async {
    if (controller.universities.isEmpty) {
      await controller.loadUniversities();
    }

    if (!mounted || controller.hasUniversity) return;

    final result = await showDialog<University>(
      context: context,
      barrierDismissible: false,
      builder: (context) => FirstSelectUniversity(
        universities: controller.universities.toList(),
      ),
    );

    if (result != null) {
      await controller.selectUniversity(result);
    } else {
      _dialogShown = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Community'),
        actions: [
          Obx(() {
            if (!controller.hasUniversity) return const SizedBox.shrink();
            return IconButton(
              tooltip: 'Change university',
              icon: const Icon(Icons.swap_horiz_rounded),
              onPressed: _showUniversitySelectionDialog,
            );
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isInitializing.value) {
          return _buildInitializingState();
        }

        if (!controller.hasUniversity) {
          return _buildNoUniversityState();
        }

        return RefreshIndicator(
          onRefresh: controller.refresh,
          color: AppColors.primary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _buildUniversityStories(),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    'Campus Feed',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              _buildPostsSection(),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildInitializingState() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildNoUniversityState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.school_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Select Your University',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Choose your campus to see posts from your university community.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: _showUniversitySelectionDialog,
              icon: const Icon(Icons.search_rounded),
              label: const Text('Select University'),
            ),
          ],
        ),
      ),
    );
  }

  // Widget _buildUniversityHeader() {
  //   return Padding(
  //     padding: const EdgeInsets.fromLTRB(
  //       AppSpacing.lg,
  //       AppSpacing.sm,
  //       AppSpacing.lg,
  //       0,
  //     ),
  //     child: DecoratedBox(
  //       decoration: BoxDecoration(
  //         gradient: const LinearGradient(
  //           colors: [AppColors.primary, AppColors.primaryDark],
  //         ),
  //         borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
  //       ),
  //       child: Padding(
  //         padding: const EdgeInsets.all(AppSpacing.lg),
  //         child: Row(
  //           children: [
  //             const Icon(Icons.apartment_rounded, color: Colors.white),
  //             const SizedBox(width: AppSpacing.md),
  //             Expanded(
  //               child: Column(
  //                 crossAxisAlignment: CrossAxisAlignment.start,
  //                 children: [
  //                   const Text(
  //                     'Your University',
  //                     style: TextStyle(color: Colors.white70, fontSize: 12),
  //                   ),
  //                   Text(
  //                     controller.selectedUniversityName.value ?? '',
  //                     maxLines: 1,
  //                     overflow: TextOverflow.ellipsis,
  //                     style: const TextStyle(
  //                       color: Colors.white,
  //                       fontWeight: FontWeight.w700,
  //                       fontSize: 16,
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //             TextButton(
  //               onPressed: () {
  //                 Navigator.push(
  //                   context,
  //                   MaterialPageRoute(
  //                     builder: (context) => HomeUniversity(
  //                       currentUserId: widget.currentUserId,
  //                       idUniversity: controller.selectedUniversityId.value!,
  //                     ),
  //                   ),
  //                 );
  //               },
  //               style: TextButton.styleFrom(foregroundColor: Colors.white),
  //               child: const Text('Open'),
  //             ),
  //           ],
  //         ),
  //       ),
  //     ),
  //   );
  // }

  Widget _buildUniversityStories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // const Padding(
        //   padding: EdgeInsets.fromLTRB(
        //     AppSpacing.lg,
        //     AppSpacing.lg,
        //     AppSpacing.lg,
        //     AppSpacing.sm,
        //   ),
        //   child: Text(
        //     'Explore Universities',
        //     style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        //   ),
        // ),
        SizedBox(height: 10,),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            itemCount: controller.orderedUniversities.length,
            itemBuilder: (context, index) {
              final university = controller.orderedUniversities[index];
              final isSelected =
                  university.id == controller.selectedUniversityId.value;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeUniversity(
                          currentUserId: widget.currentUserId,
                          idUniversity: university.id,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                            width: isSelected ? 2.5 : 1,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.surfaceVariant,
                          backgroundImage:
                              university.universityPicture.isNotEmpty
                                  ? CachedNetworkImageProvider(
                                      university.universityPicture,
                                    )
                                  : null,
                          child: university.universityPicture.isEmpty
                              ? const Icon(Icons.school_outlined, size: 22)
                              : null,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SizedBox(
                        width: 72,
                        child: Text(
                          university.universityName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPostsSection() {
    if (controller.isLoadingPosts.value) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (controller.posts.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxxl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.post_add_outlined,
                    size: 56, color: AppColors.textMuted),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No posts yet',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Be the first to share something with your campus.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final post = controller.posts[index];
          return PostContainerUniversity(
            currentUserId: widget.currentUserId,
            post: post,
            initialAuthor: controller.authorFor(post.authorId),
          );
        },
        childCount: controller.posts.length,
      ),
    );
  }
}
