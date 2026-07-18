import 'package:cloud_firestore/cloud_firestore.dart';

class UniversityFile {
  final String id;
  final String fileName;
  final String major;
  final String majorLower;
  final String fileUrl;
  final String universityId;
  final String uploadedBy;
  final String fileType;
  final Timestamp uploadedAt;

  const UniversityFile({
    required this.id,
    required this.fileName,
    required this.major,
    required this.majorLower,
    required this.fileUrl,
    required this.universityId,
    required this.uploadedBy,
    required this.fileType,
    required this.uploadedAt,
  });

  factory UniversityFile.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final major = data['major']?.toString().trim() ?? '';
    return UniversityFile(
      id: doc.id,
      fileName: data['fileName']?.toString() ?? '',
      major: major,
      majorLower: data['majorLower']?.toString() ?? major.toLowerCase(),
      fileUrl: data['fileUrl']?.toString() ?? '',
      universityId: data['universityId']?.toString() ?? '',
      uploadedBy: data['uploadedBy']?.toString() ?? '',
      fileType: data['fileType']?.toString() ?? '',
      uploadedAt: data['uploadedAt'] as Timestamp? ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fileName': fileName.trim(),
      'major': major.trim(),
      'majorLower': major.trim().toLowerCase(),
      'fileUrl': fileUrl,
      'universityId': universityId,
      'uploadedBy': uploadedBy,
      'fileType': fileType,
      'uploadedAt': uploadedAt,
    };
  }

  bool get isPdf => fileType.toLowerCase().contains('pdf');
  bool get isImage {
    final t = fileType.toLowerCase();
    return t.contains('image') ||
        t.contains('png') ||
        t.contains('jpg') ||
        t.contains('jpeg') ||
        t.contains('webp');
  }
}
