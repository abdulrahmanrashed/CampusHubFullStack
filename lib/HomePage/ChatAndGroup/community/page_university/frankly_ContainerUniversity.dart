import 'package:campushub/HomePage/Post/commentSec.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/auto_direction_text.dart';
import 'package:campushub/core/widgets/content_report_menu.dart';
import 'package:campushub/core/widgets/post_action_button.dart';
import 'package:campushub/core/widgets/share_to_chat_sheet.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/widgets/university_page_widgets.dart';
import 'package:campushub/service/model/Frankly.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:flutter/material.dart';

class FranklyContaineruniversity extends StatefulWidget {
  final String currentUserId;
  final Frankly post;

  const FranklyContaineruniversity({
    super.key,
    required this.currentUserId,
    required this.post,
  });

  @override
  State<FranklyContaineruniversity> createState() =>
      _FranklyContaineruniversityState();
}

class _FranklyContaineruniversityState extends State<FranklyContaineruniversity> {
  late int _likesCount;
  bool _isLiked = false;

  @override
  void initState() {
    super.initState();
    _likesCount = widget.post.likes;
  }

  void _shareFrankly() {
    // Strictly anonymous — never pass authorId / name.
    showShareToChatSheet(
      context: context,
      currentUserId: widget.currentUserId,
      content: SharedFranklyPayload(
        franklyText: widget.post.text.trim(),
        franklyId: widget.post.id,
        universityId: widget.post.universityId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return UniversitySurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.lg,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.secondary, Color(0xFF9333EA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radiusLg),
              ),
            ),
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: ContentReportMenu(
                    iconColor: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Anonymous confession',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AutoDirectionReadMore(
              widget.post.text,
              trimLines: 6,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
              moreStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
              lessStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: PostActionRow(
              likeButton: PostActionButton(
                icon: _isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: _isLiked ? AppColors.like : AppColors.textSecondary,
                label: _likesCount.toString(),
                isActive: _isLiked,
                onTap: () {
                  setState(() {
                    _isLiked = !_isLiked;
                    _likesCount += _isLiked ? 1 : -1;
                  });
                },
              ),
              commentButton: PostActionButton(
                icon: Icons.chat_bubble_outline_rounded,
                color: AppColors.textSecondary,
                label: '',
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => CommentSection(
                      postId: widget.post.id,
                      currentUserId: widget.currentUserId,
                    ),
                  );
                },
              ),
              repostButton: const PostActionButton(
                icon: Icons.repeat_rounded,
                color: AppColors.textSecondary,
                label: '',
              ),
              shareButton: PostActionButton(
                icon: Icons.share_outlined,
                color: AppColors.textSecondary,
                label: '',
                onTap: _shareFrankly,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
