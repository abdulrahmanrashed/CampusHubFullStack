import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  final String? imageUrl;
  final double radius;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    this.imageUrl,
    this.radius = AppSpacing.avatarSm / 2,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = imageUrl == null || imageUrl!.isEmpty
        ? CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.primaryLight,
            backgroundImage: const AssetImage('image/profileim.png'),
          )
        : CachedNetworkImage(
            imageUrl: imageUrl!,
            imageBuilder: (context, imageProvider) => CircleAvatar(
              radius: radius,
              backgroundImage: imageProvider,
            ),
            placeholder: (context, url) => CircleAvatar(
              radius: radius,
              backgroundColor: AppColors.surfaceVariant,
            ),
            errorWidget: (context, url, error) => CircleAvatar(
              radius: radius,
              backgroundColor: AppColors.surfaceVariant,
              child: Icon(Icons.person, size: radius, color: AppColors.textMuted),
            ),
          );

    if (onTap == null) return avatar;
    return GestureDetector(onTap: onTap, child: avatar);
  }
}
