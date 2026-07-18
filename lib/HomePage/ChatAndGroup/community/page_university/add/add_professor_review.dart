import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:flutter/material.dart';

class AddProfessorReview extends StatefulWidget {
  final String currentUserId;
  final String idUniversity;

  const AddProfessorReview({
    super.key,
    required this.currentUserId,
    required this.idUniversity,
  });

  @override
  State<AddProfessorReview> createState() => _AddProfessorReviewState();
}

class _AddProfessorReviewState extends State<AddProfessorReview> {
  final _formKey = GlobalKey<FormState>();
  final _professorController = TextEditingController();
  final _courseController = TextEditingController();
  final _majorController = TextEditingController();
  final _detailsController = TextEditingController();

  int _stars = 0;
  String? _starsError;
  bool _loading = false;

  static const Color _pageBg = Color(0xFFF8FAFC);
  static const Color _fieldBorder = Color(0xFFE2E8F0);

  @override
  void dispose() {
    _professorController.dispose();
    _courseController.dispose();
    _majorController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  InputDecoration _decoration({
    required String hint,
    required IconData icon,
    Color iconColor = AppColors.primary,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
      prefixIcon: Icon(icon, color: iconColor),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _fieldBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.error, width: 1.6),
      ),
    );
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    final starsValid = _stars >= 1 && _stars <= 5;

    setState(() {
      _starsError = starsValid ? null : 'الرجاء اختيار تقييم من 1 إلى 5 نجوم';
    });

    if (!formValid || !starsValid) return;

    setState(() => _loading = true);
    try {
      await DatabaseService.createProfessorReview(
        professorName: _professorController.text.trim(),
        courseName: _courseController.text.trim(),
        courseMajor: _majorController.text.trim(),
        reviewDetails: _detailsController.text.trim(),
        stars: _stars,
        universityId: widget.idUniversity,
        authorId: widget.currentUserId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال تقييمك بنجاح')),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فشل إرسال التقييم. حاول مرة أخرى')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _pageBg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        foregroundColor: const Color(0xFF1E293B),
        title: const Text(
          'تقييم أستاذ',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'شارك تجربتك مع زملائك',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'قيّم أستاذاً بناءً على مقرره وتخصصه، وساعد الطلاب الآخرين على الاختيار.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'اسم الأستاذ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _professorController,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'الرجاء إدخال اسم الأستاذ';
                          }
                          return null;
                        },
                        decoration: _decoration(
                          hint: 'مثال: د. أحمد محمد',
                          icon: Icons.person_outline_rounded,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'اسم المقرر',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _courseController,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'الرجاء إدخال اسم المقرر';
                          }
                          return null;
                        },
                        decoration: _decoration(
                          hint: 'مثال: Data Structures',
                          icon: Icons.menu_book_rounded,
                          iconColor: const Color(0xFF0891B2),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'تخصص المقرر',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _majorController,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'الرجاء إدخال التخصص';
                          }
                          return null;
                        },
                        decoration: _decoration(
                          hint: 'مثال: Software Engineering',
                          icon: Icons.school_rounded,
                          iconColor: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'تفاصيل التقييم',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _detailsController,
                        minLines: 5,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return 'الرجاء كتابة تفاصيل التقييم';
                          }
                          if (text.length < 10) {
                            return 'التفاصيل قصيرة جداً (10 أحرف على الأقل)';
                          }
                          return null;
                        },
                        decoration: _decoration(
                          hint: 'اكتب رأيك عن أسلوب التدريس، الامتحانات، التفاعل…',
                          icon: Icons.rate_review_outlined,
                        ).copyWith(
                          alignLabelWithHint: true,
                          prefixIcon: const Padding(
                            padding: EdgeInsets.only(bottom: 72),
                            child: Icon(
                              Icons.rate_review_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'التقييم بالنجوم',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _starsError != null
                                ? AppColors.error
                                : _fieldBorder,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(5, (index) {
                                final star = index + 1;
                                final selected = star <= _stars;
                                return IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _stars = star;
                                      _starsError = null;
                                    });
                                  },
                                  iconSize: 36,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  constraints: const BoxConstraints(),
                                  icon: Icon(
                                    selected
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: selected
                                        ? AppColors.warning
                                        : const Color(0xFFCBD5E1),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _stars == 0
                                  ? 'اضغط لاختيار التقييم'
                                  : '$_stars / 5',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _stars == 0
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_starsError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _starsError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.4),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'إرسال التقييم',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
