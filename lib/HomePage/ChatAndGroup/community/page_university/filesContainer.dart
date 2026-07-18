import 'package:campushub/HomePage/ChatAndGroup/community/page_university/widgets/university_page_widgets.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/content_report_menu.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/university_file.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class Filescontainer extends StatefulWidget {
  final String universityId;

  const Filescontainer({super.key, required this.universityId});

  @override
  State<Filescontainer> createState() => _FilescontainerState();
}

class _FilescontainerState extends State<Filescontainer> {
  final _searchController = TextEditingController();
  String _majorQuery = '';
  late final Stream<List<UniversityFile>> _filesStream;

  @override
  void initState() {
    super.initState();
    _filesStream = DatabaseService.watchUniversityFiles(
      universityId: widget.universityId,
    );
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final next = _searchController.text.trim();
    if (next == _majorQuery) return;
    setState(() => _majorQuery = next);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  List<UniversityFile> _filterByMajor(List<UniversityFile> files) {
    final query = _majorQuery.trim().toLowerCase();
    if (query.isEmpty) return files;

    return files.where((file) {
      final major = file.majorLower;
      return major == query || major.startsWith(query) || major.contains(query);
    }).toList();
  }

  Future<void> _openFile(UniversityFile file) async {
    final uri = Uri.tryParse(file.fileUrl);
    if (uri == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رابط الملف غير صالح')),
      );
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح الملف')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSearchField(),
        Expanded(
          child: StreamBuilder<List<UniversityFile>>(
            stream: _filesStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const UniversityEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'تعذر تحميل الملفات',
                  subtitle: 'تحقق من الاتصال وحاول مرة أخرى',
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }

              final files = _filterByMajor(snapshot.data ?? const []);
              if (files.isEmpty) {
                return UniversityEmptyState(
                  icon: Icons.folder_off_outlined,
                  title: 'لا توجد ملفات',
                  subtitle: _majorQuery.isEmpty
                      ? 'لم يتم رفع ملفات دراسية بعد. كن أول من يشارك!'
                      : 'لا توجد نتائج لتخصص "$_majorQuery"',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  0,
                  AppSpacing.sm,
                  0,
                  AppSpacing.xxxl,
                ),
                itemCount: files.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (context, index) => _buildFileCard(files[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'ابحث باسم التخصص…',
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
          suffixIcon: _majorQuery.isEmpty
              ? null
              : IconButton(
                  tooltip: 'مسح',
                  onPressed: () => _searchController.clear(),
                  icon: const Icon(Icons.clear_rounded),
                ),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 1.4),
          ),
        ),
      ),
    );
  }

  Widget _buildFileCard(UniversityFile file) {
    final iconColor = file.isPdf
        ? AppColors.error
        : (file.isImage ? AppColors.accent : AppColors.primary);
    final icon = file.isPdf
        ? Icons.picture_as_pdf_rounded
        : (file.isImage
            ? Icons.image_outlined
            : Icons.description_rounded);

    return UniversitySurfaceCard(
      onTap: () => _openFile(file),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.fileName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  file.major,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // const ContentReportMenu(),
          IconButton(
            tooltip: 'فتح / تحميل',
            onPressed: () => _openFile(file),
            icon: const Icon(
              Icons.open_in_new_rounded,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}
