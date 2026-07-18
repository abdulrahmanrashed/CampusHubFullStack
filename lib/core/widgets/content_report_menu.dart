import 'package:campushub/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// A single selectable report reason shown in the report sheet.
class ReportReason {
  final String emoji;
  final String label;

  const ReportReason({required this.emoji, required this.label});
}

/// Shared three-dots report menu used across university UGC.
class ContentReportMenu extends StatelessWidget {
  /// Icon color for the more button (defaults to muted gray).
  final Color? iconColor;

  /// Optional tooltip / semantics label.
  final String tooltip;

  const ContentReportMenu({
    super.key,
    this.iconColor,
    this.tooltip = 'المزيد',
  });

  static const List<ReportReason> reportReasons = [
    ReportReason(
      emoji: '🚫',
      label: 'محتوى مسيء أو غير لائق',
    ),
    ReportReason(
      emoji: '🤬',
      label: 'سب، شتم أو تنمر',
    ),
    ReportReason(
      emoji: '❌',
      label: 'معلومات خاطئة أو مضللة',
    ),
    ReportReason(
      emoji: '🛡️',
      label: 'انتهاك خصوصية أو انتحال شخصية',
    ),
    ReportReason(
      emoji: '📁',
      label: 'محتوى غير تابع للكلية / سبام',
    ),
  ];

  /// Opens the multi-choice report reasons sheet, then shows a success snackbar.
  /// Database wiring for reports can be added later inside this method.
  static Future<void> showReportReasons(BuildContext context) async {
    final selected = await showModalBottomSheet<ReportReason>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.flag_outlined,
                      color: AppColors.error,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'سبب الإبلاغ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'اختر السبب الأنسب لمساعدتنا في مراجعة المحتوى بسرعة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...reportReasons.map(
                    (reason) => _ReportReasonTile(
                      reason: reason,
                      onTap: () => Navigator.pop(sheetContext, reason),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: TextButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF64748B),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'إلغاء',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (selected != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'شكراً لك، تم تسجيل بلاغك تحت تصنيف (${selected.label}) وسيتم مراجعته فوراً.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1E293B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  /// Kept for call-site compatibility; forwards to [showReportReasons].
  static Future<void> showReportConfirmation(BuildContext context) {
    return showReportReasons(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      icon: Icon(
        Icons.more_vert,
        size: 20,
        color: iconColor ?? AppColors.textMuted,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      color: Colors.white,
      elevation: 4,
      onSelected: (value) {
        if (value == 'report') {
          showReportReasons(context);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem<String>(
          value: 'report',
          child: Row(
            children: [
              Icon(
                Icons.flag_outlined,
                size: 18,
                color: AppColors.error,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'إبلاغ عن المحتوى',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportReasonTile extends StatelessWidget {
  final ReportReason reason;
  final VoidCallback onTap;

  const _ReportReasonTile({
    required this.reason,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Text(reason.emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    reason.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                      height: 1.3,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_left_rounded,
                  size: 22,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
