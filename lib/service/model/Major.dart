import 'package:cloud_firestore/cloud_firestore.dart';

class Major {
  final String id;
  final String authorId;
  final String universityId;
  final String majorName;
  final String majorDetails;

  Major({
    required this.id,
    required this.authorId,
    required this.universityId,
    required this.majorName,
    this.majorDetails = '',
  });

  /// Legacy alias used by older UI call sites.
  String get major => majorName;

  factory Major.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final name = data['majorName']?.toString().trim().isNotEmpty == true
        ? data['majorName'].toString().trim()
        : (data['major']?.toString().trim() ?? '');

    return Major(
      id: doc.id,
      authorId: data['authorId']?.toString() ?? '',
      universityId: data['universityId']?.toString() ?? '',
      majorName: name,
      majorDetails: data['majorDetails']?.toString() ?? '',
    );
  }
}

class MajorAlreadyExistsException implements Exception {
  final String majorName;

  const MajorAlreadyExistsException(this.majorName);

  @override
  String toString() =>
      'This major has already been added by another student! Feel free to view or update it.';
}
