import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/add_university_controller.dart';
import 'package:campushub/HomePage/ChatAndGroup/community/page_university/home_university.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/university_follow_button.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/StorageService.dart';
import 'package:campushub/service/model/University.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class AddUniversity extends StatefulWidget {
  final String currentUserId;
  const AddUniversity({super.key, required this.currentUserId});

  @override
  State<AddUniversity> createState() => _AddUniversityState();
}

class _AddUniversityState extends State<AddUniversity> {
  late final AddUniversityController controller;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    controller = Get.put(
      AddUniversityController(currentUserId: widget.currentUserId),
      tag: widget.currentUserId,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    Get.delete<AddUniversityController>(tag: widget.currentUserId);
    super.dispose();
  }

  List<University> get _filteredUniversities {
    if (_searchQuery.isEmpty) return controller.universities;
    return controller.universities
        .where(
          (u) =>
              u.universityName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              u.location.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
  }

  void _openCreateUniversity() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CreateUniversityPage(currentUserId: widget.currentUserId),
      ),
    );
    if (created == true) {
      await controller.loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Universities'),
        actions: [
          IconButton(
            tooltip: 'Add university',
            onPressed: _openCreateUniversity,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final universities = _filteredUniversities;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: const InputDecoration(
                  hintText: 'Search universities…',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: universities.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      onRefresh: controller.loadData,
                      color: AppColors.primary,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          AppSpacing.xxxl,
                        ),
                        itemCount: universities.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final university = universities[index];
                          return _UniversityCard(
                            university: university,
                            isPrimary: controller.isPrimaryUniversity(
                              university.id,
                            ),
                            onOpen: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => HomeUniversity(
                                    currentUserId: widget.currentUserId,
                                    idUniversity: university.id,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateUniversity,
        icon: const Icon(Icons.add),
        label: const Text('Add University'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 56, color: AppColors.textMuted),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No universities found',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class _UniversityCard extends StatelessWidget {
  final University university;
  final bool isPrimary;
  final VoidCallback onOpen;

  const _UniversityCard({
    required this.university,
    required this.isPrimary,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(
              color: isPrimary
                  ? AppColors.primary.withValues(alpha: 0.35)
                  : AppColors.border,
              width: isPrimary ? 1.2 : 0.5,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: university.universityPicture.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: university.universityPicture,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            width: 56,
                            height: 56,
                            color: AppColors.surfaceVariant,
                          ),
                          errorWidget: (_, __, ___) => _avatarFallback(),
                        )
                      : _avatarFallback(),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              university.universityName,
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isPrimary) const MyCampusBadge(),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        university.location.isNotEmpty
                            ? university.location
                            : 'No location',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                      if (university.bio.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          university.bio,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _avatarFallback() {
    return Container(
      width: 56,
      height: 56,
      color: AppColors.primaryLight,
      child: const Icon(Icons.school_rounded, color: AppColors.primary),
    );
  }
}

/// Form screen for creating a new university (preserves original functionality).
class CreateUniversityPage extends StatefulWidget {
  final String currentUserId;
  const CreateUniversityPage({super.key, required this.currentUserId});

  @override
  State<CreateUniversityPage> createState() => _CreateUniversityPageState();
}

class _CreateUniversityPageState extends State<CreateUniversityPage> {
  final _formKey = GlobalKey<FormState>();
  String universityName = '';
  String location = '';
  String bio = '';
  File? universityPicture;
  bool _isLoading = false;
  final picker = ImagePicker();

  Future<void> _pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => universityPicture = File(pickedFile.path));
    }
  }

  Future<void> _saveUniversity() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    if (universityPicture == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a university image')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final universityId = const Uuid().v4();
      final imageUrl = await CloudinaryService.uploadImageToCloudinary(
        universityPicture!,
      );

      final university = University(
        id: universityId,
        universityName: universityName,
        universityPicture: imageUrl,
        location: location,
        bio: bio,
        timestamp: Timestamp.now(),
      );

      await DatabaseService.createUniversity(university);

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save university')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Create University'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveUniversity,
            child: const Text('Save'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 48,
                    backgroundColor: AppColors.surfaceVariant,
                    backgroundImage: universityPicture != null
                        ? FileImage(universityPicture!)
                        : null,
                    child: universityPicture == null
                        ? const Icon(Icons.add_a_photo_outlined, size: 32)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Text(
                  'Upload a photo under 2 MB',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                decoration: const InputDecoration(labelText: 'University Name'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
                onSaved: (v) => universityName = v!.trim(),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                maxLength: 100,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Bio'),
                onSaved: (v) => bio = v?.trim() ?? '',
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Location'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
                onSaved: (v) => location = v!.trim(),
              ),
              if (_isLoading) ...[
                const SizedBox(height: AppSpacing.xl),
                const Center(child: CircularProgressIndicator()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
