import 'package:campushub/HomePage/ChatAndGroup/community/page_university/major_details_page.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/widgets/university_page_widgets.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/content_report_menu.dart';
import 'package:campushub/service/model/Major.dart';
import 'package:flutter/material.dart';

class Majorcontainer extends StatelessWidget {
  final Major major;

  const Majorcontainer({super.key, required this.major});

  void _openDetails(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MajorDetailsPage(major: major),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return UniversitySurfaceCard(
      accentColor: AppColors.primary,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openDetails(context),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      major.majorName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E293B),
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // const ContentReportMenu(),
          const SizedBox(width: 2),
          InkWell(
            onTap: () => _openDetails(context),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.textMuted.withValues(alpha: 0.8),
                size: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
