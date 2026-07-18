import 'package:campushub/HomePage/Chat/group_chat_room_page.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/chat_service.dart';
import 'package:campushub/service/model/group_chat.dart';
import 'package:flutter/material.dart';

class SearchStudyGroupsPage extends StatefulWidget {
  final String currentUserId;

  const SearchStudyGroupsPage({super.key, required this.currentUserId});

  @override
  State<SearchStudyGroupsPage> createState() => _SearchStudyGroupsPageState();
}

class _SearchStudyGroupsPageState extends State<SearchStudyGroupsPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _universityId;
  bool _loadingUniversity = true;
  final Set<String> _joiningGroupIds = {};
  Stream<List<GroupChat>>? _groupsStream;

  @override
  void initState() {
    super.initState();
    _loadUniversity();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final next = _searchController.text.trim();
    if (next == _searchQuery) return;
    setState(() => _searchQuery = next);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUniversity() async {
    final uni = await DatabaseService.getUserUniversity(widget.currentUserId);
    if (!mounted) return;
    final universityId = uni['universityId'];
    setState(() {
      _universityId = universityId;
      _loadingUniversity = false;
      if (universityId != null && universityId.isNotEmpty) {
        _groupsStream = ChatService.searchPublicStudyGroups(
          universityId: universityId,
        );
      }
    });
  }

  Future<void> _joinGroup(GroupChat group) async {
    if (_joiningGroupIds.contains(group.id)) return;

    setState(() => _joiningGroupIds.add(group.id));
    try {
      await ChatService.joinPublicGroup(group.id, widget.currentUserId);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => GroupChatRoomPage(
            groupId: group.id,
            currentUserId: widget.currentUserId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('StateError: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _joiningGroupIds.remove(group.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('البحث عن جروب دراسة'),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'ابحث باسم الجروب أو التخصص...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'مسح',
                        onPressed: () {
                          _searchController.clear();
                        },
                        icon: const Icon(Icons.clear_rounded),
                      ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loadingUniversity) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_universityId == null || _universityId!.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xxxl),
          child: Text(
            'حدّد جامعتك في الملف الشخصي للبحث عن جروبات دراسة',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }

    return StreamBuilder<List<GroupChat>>(
      // Cached stream so typing only refilters locally.
      stream: _groupsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xxxl),
              child: Text(
                'تعذر تحميل الجروبات. حاول مرة أخرى.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final groups = ChatService.filterGroupsBySearch(
          snapshot.data ?? const [],
          _searchQuery,
        );
        if (groups.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxxl),
              child: Text(
                _searchQuery.isEmpty
                    ? 'لا توجد جروبات دراسة في جامعتك بعد'
                    : 'لا توجد جروبات مطابقة لـ "$_searchQuery"',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          itemCount: groups.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final group = groups[index];
            final isMember = group.isMember(widget.currentUserId);
            final isJoining = _joiningGroupIds.contains(group.id);

            return Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${group.major ?? ''} • ${group.universityName ?? ''}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        Icons.people_outline_rounded,
                        size: 16,
                        color: AppColors.textMuted.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${group.members.length} عضو',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const Spacer(),
                      if (isMember)
                        const Text(
                          'عضو',
                          style: TextStyle(
                            color: AppColors.success,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else
                        FilledButton(
                          onPressed: isJoining ? null : () => _joinGroup(group),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(88, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          child: isJoining
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('انضمام'),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
