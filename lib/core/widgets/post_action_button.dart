import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

class PostActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool isActive;
  final bool alwaysShowLabel;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const PostActionButton({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    this.isActive = false,
    this.alwaysShowLabel = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final background = isActive
        ? color.withValues(alpha: 0.12)
        : AppColors.surfaceVariant;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Hide label when slot is too narrow unless explicitly forced (e.g. counts).
        final showLabel = alwaysShowLabel ||
            (label.isNotEmpty && constraints.maxWidth >= 48);

        return Material(
          color: background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: showLabel ? AppSpacing.sm : AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.max,
                children: [
                  Icon(icon, size: 18, color: color),
                  if (showLabel) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isActive ? color : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class PostActionRow extends StatelessWidget {
  final Widget likeButton;
  final Widget commentButton;
  final Widget? viewsButton;
  final Widget? repostButton;
  final Widget? shareButton;
  final bool showTopBorder;

  const PostActionRow({
    super.key,
    required this.likeButton,
    required this.commentButton,
    this.viewsButton,
    this.repostButton,
    this.shareButton,
    this.showTopBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      decoration: showTopBorder
          ? const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.border, width: 0.5),
              ),
            )
          : null,
      child: Row(
        children: [
          Expanded(child: likeButton),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: commentButton),
          if (viewsButton != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: viewsButton!),
          ],
          if (repostButton != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: repostButton!),
          ],
          if (shareButton != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: shareButton!),
          ],
        ],
      ),
    );
  }
}
