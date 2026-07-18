import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/model/UploadPdf.dart';
import 'package:flutter/material.dart';

abstract final class BookUiHelpers {
  static String priceLabel(UploadPdf book) {
    final isFree = book.priceType.toLowerCase() == 'free';
    if (isFree) return 'Free / Donation';
    if (book.price != null && book.price! > 0) {
      return '${book.price!.toStringAsFixed(0)} JD';
    }
    return 'Paid';
  }

  static bool isFree(UploadPdf book) =>
      book.priceType.toLowerCase() == 'free';

  static String statusLabel(UploadPdf book) =>
      book.isSold ? 'Sold' : 'Available';

  static Color statusColor(UploadPdf book) =>
      book.isSold ? AppColors.error : AppColors.success;
}

class BookPriceBadge extends StatelessWidget {
  final UploadPdf book;
  final bool compact;

  const BookPriceBadge({
    super.key,
    required this.book,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isFree = BookUiHelpers.isFree(book);
    final color = isFree ? AppColors.success : AppColors.primary;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 3 : AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        BookUiHelpers.priceLabel(book),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class BookStatusBadge extends StatelessWidget {
  final UploadPdf book;
  final bool compact;

  const BookStatusBadge({
    super.key,
    required this.book,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = BookUiHelpers.statusColor(book);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 3 : AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        BookUiHelpers.statusLabel(book),
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
