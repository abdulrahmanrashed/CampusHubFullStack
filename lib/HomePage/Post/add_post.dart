import 'dart:io';

import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/user_avatar.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/Post.dart';
import 'package:campushub/service/model/StorageService.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:characters/characters.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

enum _PostMediaType { none, image, video, file }

class _PostCategory {
  final String id;
  final String label;

  const _PostCategory({required this.id, required this.label});
}

class AddPost extends StatefulWidget {
  final String currentUserId;
  const AddPost({super.key, required this.currentUserId});

  @override
  State<AddPost> createState() => _AddPostState();
}

class _AddPostState extends State<AddPost> {
  static const int _maxPostLength = 550;

  static const _categories = [
    _PostCategory(id: 'general', label: 'عام 📝'),
    _PostCategory(id: 'question', label: 'سؤال ❓'),
    _PostCategory(id: 'summary', label: 'ملخص دراسي 📚'),
    _PostCategory(id: 'link', label: 'رابط مهم 🔗'),
  ];

  final _textController = TextEditingController();
  final _focusNode = FocusNode();
  final _imagePicker = ImagePicker();

  String _selectedCategoryId = _categories.first.id;
  _PostMediaType _mediaType = _PostMediaType.none;
  File? _pickedImage;
  File? _pickedVideo;
  File? _pickedFile;
  String? _pickedFileName;
  bool _loading = false;
  TextAlign _textAlign = TextAlign.right;

  TextDirection get _textDirection =>
      _textAlign == TextAlign.right ? TextDirection.rtl : TextDirection.ltr;

  void _onPostTextChanged(String text) {
    if (text.trim().isNotEmpty) {
      final firstChar = text.trim().characters.first;
      final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(firstChar);
      _textAlign = isArabic ? TextAlign.right : TextAlign.left;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _canPost {
    if (_loading) return false;
    return _textController.text.trim().isNotEmpty ||
        _mediaType != _PostMediaType.none;
  }

  void _clearMedia() {
    setState(() {
      _mediaType = _PostMediaType.none;
      _pickedImage = null;
      _pickedVideo = null;
      _pickedFile = null;
      _pickedFileName = null;
    });
  }

  Future<void> _pickImage() async {
    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 72,
    );
    if (image == null) return;
    setState(() {
      _mediaType = _PostMediaType.image;
      _pickedImage = File(image.path);
      _pickedVideo = null;
      _pickedFile = null;
      _pickedFileName = null;
    });
  }

  Future<void> _pickVideo() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video == null) return;
    setState(() {
      _mediaType = _PostMediaType.video;
      _pickedVideo = File(video.path);
      _pickedImage = null;
      _pickedFile = null;
      _pickedFileName = null;
    });
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
    );
    if (result == null || result.files.single.path == null) return;
    setState(() {
      _mediaType = _PostMediaType.file;
      _pickedFile = File(result.files.single.path!);
      _pickedFileName = result.files.single.name;
      _pickedImage = null;
      _pickedVideo = null;
    });
  }

  Future<void> _submitPost() async {
    if (!_canPost) return;

    setState(() => _loading = true);

    try {
      var postText = _textController.text.trim();
      var imageUrl = '';

      if (_mediaType == _PostMediaType.image && _pickedImage != null) {
        imageUrl = await StorageService.uploadPostPicture(
          _pickedImage!,
          widget.currentUserId,
        );
      } else if (_mediaType == _PostMediaType.video && _pickedVideo != null) {
        imageUrl = await CloudinaryService.uploadVideoToCloudinary(
          _pickedVideo!,
        );
      } else if (_mediaType == _PostMediaType.file && _pickedFile != null) {
        final fileUrl = await CloudinaryService.uploadPdfToCloudinary(
          _pickedFile!,
        );
        final attachmentLine = '📎 ${_pickedFileName ?? 'ملف'}: $fileUrl';
        postText = postText.isEmpty
            ? attachmentLine
            : '$postText\n\n$attachmentLine';
      }

      final post = Post(
        text: postText,
        authorId: widget.currentUserId,
        image: imageUrl,
        likes: 0,
        retweets: 0,
        timestamp: Timestamp.fromDate(DateTime.now()),
        id: '',
      );

      DatabaseService.createPost(
        post,
        category: _selectedCategoryId,
      );

      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر نشر المنشور. حاول مرة أخرى.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _userSubtitle(UserModel user) {
    if (user.university_n.trim().isNotEmpty) {
      return user.university_n;
    }
    return 'طالب جامعي';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: const Text(
            'إلغاء',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
        leadingWidth: 72,
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.lg, right: 15),
            child: FilledButton(
              onPressed: _canPost ? _submitPost : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.primaryLight,
                disabledForegroundColor: AppColors.textMuted,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.sm,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                ),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'نشر',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryLight,
            ),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StreamBuilder<DocumentSnapshot>(
                    stream: usersRef.doc(widget.currentUserId).snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Row(
                          children: [
                            UserAvatar(radius: 22),
                            SizedBox(width: AppSpacing.md),
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ],
                        );
                      }

                      final user = UserModel.fromDoc(snapshot.data!);
                      return Row(
                        children: [
                          UserAvatar(
                            imageUrl: user.profilePicture,
                            radius: 22,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _userSubtitle(user),
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: _textController,
                    focusNode: _focusNode,
                    autofocus: true,
                    maxLines: null,
                    minLines: 3,
                    maxLength: _maxPostLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    textAlign: _textAlign,
                    textDirection: _textDirection,
                    onChanged: _onPostTextChanged,
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) {
                      final limit = maxLength ?? _maxPostLength;
                      final nearLimit = currentLength >= (limit * 0.9).round();
                      return Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            '$currentLength/$limit',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: nearLimit
                                  ? AppColors.error
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      );
                    },
                    style: const TextStyle(
                      fontSize: 20,
                      height: 1.45,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w400,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.surfaceVariant,
                      hintText:
                          'شارك زملائك ملخصاً، سؤالاً، أو فكرة...\nماذا يدور في ذهنك الجامعي اليوم؟',
                      hintStyle: const TextStyle(
                        fontSize: 20,
                        height: 1.45,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w400,
                      ),
                      contentPadding: const EdgeInsets.all(AppSpacing.lg),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  if (_mediaType != _PostMediaType.none) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _buildMediaPreview(),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  _buildCategoryChips(),
                ],
              ),
            ),
          ),
          _buildBottomMediaBar(),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategoryId == category.id;
          return ChoiceChip(
            label: Text(category.label),
            selected: isSelected,
            onSelected: _loading
                ? null
                : (_) => setState(() => _selectedCategoryId = category.id),
            showCheckmark: false,
            labelStyle: TextStyle(
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
            backgroundColor: AppColors.surfaceVariant,
            selectedColor: AppColors.primaryLight,
            side: BorderSide(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          );
        },
      ),
    );
  }

  Widget _buildBottomMediaBar() {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.border, width: 0.5),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            _MediaActionButton(
              icon: Icons.image_outlined,
              label: 'صورة',
              onTap: _loading ? null : _pickImage,
            ),
            const SizedBox(width: AppSpacing.sm),
            _MediaActionButton(
              icon: Icons.videocam_outlined,
              label: 'فيديو',
              onTap: _loading ? null : _pickVideo,
            ),
            const SizedBox(width: AppSpacing.sm),
            _MediaActionButton(
              icon: Icons.attach_file_rounded,
              label: 'ملف',
              onTap: _loading ? null : _pickFile,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaPreview() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: switch (_mediaType) {
            _PostMediaType.image => AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.file(
                  _pickedImage!,
                  fit: BoxFit.cover,
                ),
              ),
            _PostMediaType.video => AspectRatio(
                aspectRatio: 16 / 10,
                child: ColoredBox(
                  color: AppColors.textPrimary.withValues(alpha: 0.85),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.play_circle_outline_rounded,
                        color: Colors.white,
                        size: 56,
                      ),
                      SizedBox(height: AppSpacing.sm),
                      Text(
                        'فيديو جاهز للنشر',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            _PostMediaType.file => Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _pickedFileName ?? 'ملف مرفق',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'سيتم إرفاق الملف مع المنشور',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            _PostMediaType.none => const SizedBox.shrink(),
          },
        ),
        Positioned(
          top: AppSpacing.sm,
          right: AppSpacing.sm,
          child: Material(
            color: Colors.black.withValues(alpha: 0.55),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: _loading ? null : _clearMedia,
              customBorder: const CircleBorder(),
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MediaActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _MediaActionButton({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: onTap == null
                    ? AppColors.textMuted
                    : AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: TextStyle(
                  color: onTap == null
                      ? AppColors.textMuted
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
