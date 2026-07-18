import 'package:cloud_firestore/cloud_firestore.dart';

class ProfessorReview {
  final String id;
  final String professorName;
  final String professorNameLower;
  final String courseName;
  final String courseMajor;
  final String reviewDetails;
  final int stars;
  final String universityId;
  final String authorId;
  final Timestamp createdAt;

  const ProfessorReview({
    required this.id,
    required this.professorName,
    required this.professorNameLower,
    required this.courseName,
    required this.courseMajor,
    required this.reviewDetails,
    required this.stars,
    required this.universityId,
    required this.authorId,
    required this.createdAt,
  });

  factory ProfessorReview.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final name = data['professorName']?.toString().trim() ?? '';
    final rawStars = data['stars'];
    final stars = rawStars is int
        ? rawStars
        : int.tryParse(rawStars?.toString() ?? '') ?? 0;

    return ProfessorReview(
      id: doc.id,
      professorName: name,
      professorNameLower:
          data['professorNameLower']?.toString() ?? name.toLowerCase(),
      courseName: data['courseName']?.toString().trim() ?? '',
      courseMajor: data['courseMajor']?.toString().trim() ?? '',
      reviewDetails: data['reviewDetails']?.toString().trim() ?? '',
      stars: stars.clamp(1, 5),
      universityId: data['universityId']?.toString() ?? '',
      authorId: data['authorId']?.toString() ?? '',
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
    );
  }
}

/// Aggregated professor card for Google-Maps-style average rating display.
class ProfessorRatingSummary {
  final String professorName;
  final String professorNameLower;
  final List<ProfessorReview> reviews;

  const ProfessorRatingSummary({
    required this.professorName,
    required this.professorNameLower,
    required this.reviews,
  });

  int get totalReviews => reviews.length;

  double get averageRating {
    if (reviews.isEmpty) return 0;
    final sum = reviews.fold<int>(0, (acc, r) => acc + r.stars);
    return sum / reviews.length;
  }

  /// Primary course/major hint from the most recent review.
  String get primaryCourseMajor {
    if (reviews.isEmpty) return '';
    final latest = reviews.first;
    final course = latest.courseName;
    final major = latest.courseMajor;
    if (course.isNotEmpty && major.isNotEmpty) return '$course • $major';
    if (course.isNotEmpty) return course;
    return major;
  }

  static List<ProfessorRatingSummary> fromReviews(
    List<ProfessorReview> reviews,
  ) {
    final byProfessor = <String, List<ProfessorReview>>{};
    final displayNames = <String, String>{};

    for (final review in reviews) {
      final key = review.professorNameLower;
      byProfessor.putIfAbsent(key, () => []).add(review);
      displayNames.putIfAbsent(key, () => review.professorName);
    }

    final summaries = byProfessor.entries.map((entry) {
      final list = List<ProfessorReview>.from(entry.value)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return ProfessorRatingSummary(
        professorName: displayNames[entry.key] ?? entry.key,
        professorNameLower: entry.key,
        reviews: list,
      );
    }).toList();

    summaries.sort((a, b) {
      final byAvg = b.averageRating.compareTo(a.averageRating);
      if (byAvg != 0) return byAvg;
      return b.totalReviews.compareTo(a.totalReviews);
    });

    return summaries;
  }
}
