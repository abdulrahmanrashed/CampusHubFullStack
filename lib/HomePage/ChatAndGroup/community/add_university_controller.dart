import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/University.dart';
import 'package:get/get.dart';

class AddUniversityController extends GetxController {
  AddUniversityController({required this.currentUserId});

  final String currentUserId;

  final isLoading = true.obs;
  final universities = <University>[].obs;
  final primaryUniversityId = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  Future<void> loadData() async {
    isLoading.value = true;
    try {
      final results = await Future.wait([
        DatabaseService.getUniversities(),
        DatabaseService.getUserUniversity(currentUserId),
      ]);

      universities.assignAll(results[0] as List<University>);

      final userUniversity = results[1] as Map<String, String?>;
      final primaryId = userUniversity['universityId'];
      if (primaryId != null && primaryId.isNotEmpty) {
        primaryUniversityId.value = primaryId;
      }
    } finally {
      isLoading.value = false;
    }
  }

  bool isPrimaryUniversity(String universityId) =>
      primaryUniversityId.value == universityId;
}
