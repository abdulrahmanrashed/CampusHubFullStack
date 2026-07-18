import 'package:campushub/service/DatabaseService.dart';
import 'package:get/get.dart';

class UniversityFollowController extends GetxController {
  UniversityFollowController({
    required this.currentUserId,
    required this.universityId,
  });

  final String currentUserId;
  final String universityId;

  final isLoading = true.obs;
  final isTogglingFollow = false.obs;
  final isFollowing = false.obs;
  final primaryUniversityId = RxnString();

  bool get isPrimary => primaryUniversityId.value == universityId;

  @override
  void onInit() {
    super.onInit();
    loadFollowState();
  }

  Future<void> loadFollowState() async {
    isLoading.value = true;
    try {
      final results = await Future.wait([
        DatabaseService.getUserUniversity(currentUserId),
        DatabaseService.isSubscribedToUniversity(currentUserId, universityId),
      ]);

      final userUniversity = results[0] as Map<String, String?>;
      final primaryId = userUniversity['universityId'];
      if (primaryId != null && primaryId.isNotEmpty) {
        primaryUniversityId.value = primaryId;
      }

      final subscribed = results[1] as bool;
      isFollowing.value = subscribed || isPrimary;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> toggleFollow() async {
    if (isPrimary || isTogglingFollow.value) return;

    isTogglingFollow.value = true;
    final wasFollowing = isFollowing.value;

    isFollowing.value = !wasFollowing;

    try {
      if (wasFollowing) {
        await DatabaseService.unsubscribeUniversity(
          currentUserId,
          universityId,
        );
      } else {
        await DatabaseService.subscribeUniversity(
          currentUserId,
          universityId,
        );
      }
    } catch (_) {
      isFollowing.value = wasFollowing;
      Get.snackbar(
        'Error',
        'Could not update follow status. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isTogglingFollow.value = false;
    }
  }
}
