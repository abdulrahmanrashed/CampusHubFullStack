import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

class UniversityFollowButton extends StatelessWidget {
  final bool isPrimary;
  final bool isFollowing;
  final VoidCallback? onTap;
  final bool onDarkBackground;
  final bool isLoading;

  const UniversityFollowButton({
    super.key,
    required this.isPrimary,
    required this.isFollowing,
    this.onTap,
    this.onDarkBackground = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        height: 36,
        width: 36,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: onDarkBackground ? Colors.white : AppColors.primary,
        ),
      );
    }

    if (isPrimary) {
      return FilledButton.tonal(
        onPressed: null,
        style: FilledButton.styleFrom(
          disabledBackgroundColor: onDarkBackground
              ? Colors.white.withValues(alpha: 0.2)
              : AppColors.primaryLight,
          disabledForegroundColor:
              onDarkBackground ? Colors.white : AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          minimumSize: const Size(0, 38),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 16),
            SizedBox(width: AppSpacing.xs),
            Text('Followed', style: TextStyle(fontSize: 13)),
          ],
        ),
      );
    }

    if (isFollowing) {
      return OutlinedButton(
        onPressed: isLoading ? null : onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor:
              onDarkBackground ? Colors.white : AppColors.textSecondary,
          side: BorderSide(
            color: onDarkBackground ? Colors.white70 : AppColors.border,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          minimumSize: const Size(0, 38),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check, size: 16),
            SizedBox(width: AppSpacing.xs),
            Text('Following', style: TextStyle(fontSize: 13)),
          ],
        ),
      );
    }

    return FilledButton(
      onPressed: isLoading ? null : onTap,
      style: FilledButton.styleFrom(
        backgroundColor: onDarkBackground ? Colors.white : AppColors.primary,
        foregroundColor: onDarkBackground ? AppColors.primary : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        minimumSize: const Size(0, 38),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: const Text('Follow', style: TextStyle(fontSize: 13)),
    );
  }
}

class MyCampusBadge extends StatelessWidget {
  final bool onDarkBackground;

  const MyCampusBadge({super.key, this.onDarkBackground = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: onDarkBackground
            ? Colors.white.withValues(alpha: 0.2)
            : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: onDarkBackground
            ? Border.all(color: Colors.white.withValues(alpha: 0.35))
            : null,
      ),
      child: Text(
        'My Campus',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: onDarkBackground ? Colors.white : AppColors.primary,
        ),
      ),
    );
  }
}
