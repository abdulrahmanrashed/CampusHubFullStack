import 'package:campushub/HomePage/ChatAndGroup/community/page_university/widgets/university_page_widgets.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/content_report_menu.dart';
import 'package:campushub/core/widgets/share_to_chat_sheet.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/professor_review.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Ratings tab — Google-Maps-style aggregated professor ratings.
class ProfessorRatingsList extends StatelessWidget {
  final String universityId;
  final String currentUserId;
  final String? focusProfessorName;

  const ProfessorRatingsList({
    super.key,
    required this.universityId,
    required this.currentUserId,
    this.focusProfessorName,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ProfessorRatingSummary>>(
      stream: DatabaseService.watchProfessorRatingSummaries(universityId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const UniversityEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'تعذر تحميل التقييمات',
            subtitle: 'تحقق من الاتصال وحاول مرة أخرى',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final summaries = snapshot.data ?? const <ProfessorRatingSummary>[];
        if (summaries.isEmpty) {
          return const UniversityEmptyState(
            icon: Icons.star_outline_rounded,
            title: 'لا توجد تقييمات بعد',
            subtitle: 'كن أول من يقيّم أستاذاً عبر قائمة المشاركة',
          );
        }

        final focusKey = focusProfessorName?.trim().toLowerCase() ?? '';

        return ListView.separated(
          padding:
              const EdgeInsets.fromLTRB(0, AppSpacing.sm, 0, AppSpacing.xxxl),
          itemCount: summaries.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final summary = summaries[index];
            final shouldExpand = focusKey.isNotEmpty &&
                summary.professorNameLower == focusKey;
            return ProfessorRatingCard(
              summary: summary,
              currentUserId: currentUserId,
              initiallyExpanded: shouldExpand,
            );
          },
        );
      },
    );
  }
}

class ProfessorRatingCard extends StatefulWidget {
  final ProfessorRatingSummary summary;
  final String currentUserId;
  final bool initiallyExpanded;

  const ProfessorRatingCard({
    super.key,
    required this.summary,
    required this.currentUserId,
    this.initiallyExpanded = false,
  });

  @override
  State<ProfessorRatingCard> createState() => _ProfessorRatingCardState();
}

class _ProfessorRatingCardState extends State<ProfessorRatingCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant ProfessorRatingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initiallyExpanded && !oldWidget.initiallyExpanded) {
      _expanded = true;
    }
  }

  void _shareReview(ProfessorReview review) {
    showShareToChatSheet(
      context: context,
      currentUserId: widget.currentUserId,
      content: SharedRatingPayload(
        profName: review.professorName,
        courseName: review.courseName,
        rating: review.stars,
        reviewText: review.reviewDetails,
        reviewId: review.id,
        universityId: review.universityId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final avg = summary.averageRating;
    final avgLabel = avg.toStringAsFixed(1);

    return UniversitySurfaceCard(
      accentColor: AppColors.warning,
      onTap: () => setState(() => _expanded = !_expanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: AppColors.warning,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.professorName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    if (summary.primaryCourseMajor.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        summary.primaryCourseMajor,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const ContentReportMenu(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Text(
                '$avgLabel / 5',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(width: 10),
              _StarRow(rating: avg, size: 20),
              const Spacer(),
              Text(
                '${summary.totalReviews} تقييم',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                _expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: AppColors.textMuted,
                size: 22,
              ),
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'آراء الطلاب',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...summary.reviews.map(
              (review) => _ReviewTile(
                review: review,
                onShare: () => _shareReview(review),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  final double rating;
  final double size;

  const _StarRow({required this.rating, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        IconData icon;
        if (rating >= starIndex) {
          icon = Icons.star_rounded;
        } else if (rating >= starIndex - 0.5) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return Icon(
          icon,
          size: size,
          color: rating > 0 ? AppColors.warning : AppColors.textMuted,
        );
      }),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final ProfessorReview review;
  final VoidCallback onShare;

  const _ReviewTile({
    required this.review,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('d MMM yyyy').format(review.createdAt.toDate());

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StarRow(rating: review.stars.toDouble(), size: 16),
              const SizedBox(width: 8),
              Text(
                '${review.stars}/5',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const Spacer(),
              Text(
                dateLabel,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                ),
              ),
              IconButton(
                tooltip: 'مشاركة',
                onPressed: onShare,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.share_outlined,
                  size: 18,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${review.courseName} • ${review.courseMajor}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            review.reviewDetails,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}

/// Legacy single-review card (kept for compatibility).
@Deprecated('Use ProfessorRatingCard instead')
class UniversityRatingCard extends StatelessWidget {
  final String authorName;
  final String reviewText;
  final double rating;
  final String? timestampLabel;

  const UniversityRatingCard({
    super.key,
    required this.authorName,
    required this.reviewText,
    required this.rating,
    this.timestampLabel,
  });

  @override
  Widget build(BuildContext context) {
    return UniversitySurfaceCard(
      accentColor: AppColors.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  authorName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              const ContentReportMenu(),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _StarRow(rating: rating),
          const SizedBox(height: AppSpacing.sm),
          Text(reviewText),
        ],
      ),
    );
  }
}
