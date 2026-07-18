import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  final int index;
  final String currentUserId;
  final Function(int) onDestinationSelected;

  const CustomBottomNavigationBar({
    super.key,
    required this.index,
    required this.onDestinationSelected,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).navigationBarTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBarTheme(
        data: theme,
        child: NavigationBar(
          height: 68,
          backgroundColor: AppColors.surface,
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          selectedIndex: index,
          onDestinationSelected: onDestinationSelected,
          destinations: [
            _buildDestination('image/post.png', 'Posts', 0),
            _buildDestination('image/book.png', 'Books', 1),
            _buildDestination('image/upload.png', 'Upload', 2),
            _buildDestination('image/social_media.png', 'Community', 3),
          ],
        ),
      ),
    );
  }

  NavigationDestination _buildDestination(String path, String label, int i) {
    final isSelected = index == i;
    return NavigationDestination(
      icon: Opacity(
        opacity: isSelected ? 1.0 : 0.55,
        child: SizedBox(
          height: AppSpacing.xxl,
          width: AppSpacing.xxl,
          child: Image.asset(
            path,
            color: isSelected ? AppColors.primary : AppColors.textMuted,
          ),
        ),
      ),
      label: label,
    );
  }
}
