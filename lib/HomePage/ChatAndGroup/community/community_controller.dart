import 'dart:async';

import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:campushub/service/model/University.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:get/get.dart';

class CommunityController extends GetxController {
  CommunityController({required this.currentUserId});

  final String currentUserId;

  final isInitializing = true.obs;
  final isSelectingUniversity = false.obs;
  final isLoadingPosts = true.obs;

  final selectedUniversityId = RxnString();
  final selectedUniversityName = RxnString();

  final universities = <University>[].obs;
  final posts = <PostUniversity>[].obs;

  final Map<String, UserModel> _authorCache = {};

  StreamSubscription<List<PostUniversity>>? _postsSubscription;

  UserModel? authorFor(String authorId) => _authorCache[authorId];

  bool get hasUniversity =>
      selectedUniversityId.value != null &&
      selectedUniversityId.value!.isNotEmpty;

  /// Universities with the user's selected campus pinned to index 0 (left).
  List<University> get orderedUniversities {
    if (!hasUniversity || universities.isEmpty) {
      return universities.toList();
    }

    final selectedId = selectedUniversityId.value!;
    final selectedIndex =
        universities.indexWhere((university) => university.id == selectedId);

    if (selectedIndex <= 0) {
      return universities.toList();
    }

    final ordered = List<University>.from(universities);
    final selected = ordered.removeAt(selectedIndex);
    ordered.insert(0, selected);
    return ordered;
  }

  void _sortUniversitiesWithSelectedFirst() {
    universities.assignAll(orderedUniversities);
  }

  @override
  void onInit() {
    super.onInit();
    bootstrap();
  }

  Future<void> bootstrap() async {
    isInitializing.value = true;
    try {
      await loadUniversities();
      await loadUserUniversity();
      _sortUniversitiesWithSelectedFirst();
      await _resolveLegacyUniversitySelection();

      if (hasUniversity) {
        _subscribeToPosts(selectedUniversityId.value!);
      } else {
        isLoadingPosts.value = false;
      }
    } finally {
      isInitializing.value = false;
    }
  }

  Future<void> _resolveLegacyUniversitySelection() async {
    if (hasUniversity) return;

    final name = selectedUniversityName.value;
    if (name == null || name.isEmpty) return;

    University? match;
    for (final university in universities) {
      if (university.universityName == name) {
        match = university;
        break;
      }
    }

    if (match != null) {
      await selectUniversity(match);
    }
  }

  Future<void> loadUniversities() async {
    final list = await DatabaseService.getUniversities();
    universities.assignAll(list);
    _sortUniversitiesWithSelectedFirst();
  }

  Future<void> loadUserUniversity() async {
    final data = await DatabaseService.getUserUniversity(currentUserId);
    final id = data['universityId'];
    final name = data['universityName'];

    if (id != null && id.isNotEmpty) {
      selectedUniversityId.value = id;
    }
    if (name != null && name.isNotEmpty) {
      selectedUniversityName.value = name;
    }
  }

  Future<void> selectUniversity(University university) async {
    if (isSelectingUniversity.value) return;

    isSelectingUniversity.value = true;
    isLoadingPosts.value = true;

    try {
      await DatabaseService.setUserUniversity(
        currentUserId,
        universityId: university.id,
        universityName: university.universityName,
      );
      await DatabaseService.subscribeUniversity(
        currentUserId,
        university.id,
      );

      selectedUniversityId.value = university.id;
      selectedUniversityName.value = university.universityName;

      _sortUniversitiesWithSelectedFirst();
      _subscribeToPosts(university.id);
    } finally {
      isSelectingUniversity.value = false;
    }
  }

  Future<void> refresh() async {
    if (!hasUniversity) {
      await loadUserUniversity();
      return;
    }

    isLoadingPosts.value = true;
    _subscribeToPosts(selectedUniversityId.value!);
  }

  void _subscribeToPosts(String universityId) {
    _postsSubscription?.cancel();
    isLoadingPosts.value = true;

    _postsSubscription =
        DatabaseService.watchUniversityPosts(universityId).listen(
      (items) async {
        isLoadingPosts.value = true;
        await _prefetchAuthors(items);
        posts.assignAll(items);
        isLoadingPosts.value = false;
      },
      onError: (_) {
        posts.clear();
        isLoadingPosts.value = false;
      },
    );
  }

  Future<void> _prefetchAuthors(List<PostUniversity> items) async {
    final uncachedIds = items
        .map((post) => post.authorId)
        .where((id) => !_authorCache.containsKey(id))
        .toSet();

    if (uncachedIds.isEmpty) return;

    await Future.wait(
      uncachedIds.map((id) async {
        final doc = await usersRef.doc(id).get();
        if (doc.exists) {
          _authorCache[id] = UserModel.fromDoc(doc);
        }
      }),
    );
  }

  @override
  void onClose() {
    _postsSubscription?.cancel();
    super.onClose();
  }
}
