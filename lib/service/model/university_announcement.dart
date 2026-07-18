import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Official academic announcement categories.
abstract final class AnnouncementCategory {
  static const dropAdd = 'سحب وإضافة';
  static const examSchedules = 'جداول اختبارات';
  static const general = 'إعلانات عامة';
  static const holidays = 'عطل رسمية';

  static const List<String> all = [
    dropAdd,
    examSchedules,
    general,
    holidays,
  ];

  static Color accentColor(String category) {
    switch (category) {
      case examSchedules:
        return const Color(0xFFEF4444);
      case dropAdd:
        return const Color(0xFF10B981);
      case holidays:
        return const Color(0xFFF59E0B);
      case general:
      default:
        return const Color(0xFF2563EB);
    }
  }

  static Color badgeBackground(String category) {
    return accentColor(category).withValues(alpha: 0.12);
  }

  static IconData icon(String category) {
    switch (category) {
      case examSchedules:
        return Icons.assignment_outlined;
      case dropAdd:
        return Icons.swap_horiz_rounded;
      case holidays:
        return Icons.event_available_rounded;
      case general:
      default:
        return Icons.campaign_rounded;
    }
  }
}

enum AnnouncementReaction { none, like, dislike }

class UniversityAnnouncement {
  final String id;
  final String title;
  final String category;
  final String content;
  final String attachmentUrl;
  final String universityId;
  final String authorId;
  final Timestamp createdAt;
  final int likesCount;
  final int dislikesCount;
  final int commentsCount;

  const UniversityAnnouncement({
    required this.id,
    required this.title,
    required this.category,
    required this.content,
    this.attachmentUrl = '',
    required this.universityId,
    required this.authorId,
    required this.createdAt,
    this.likesCount = 0,
    this.dislikesCount = 0,
    this.commentsCount = 0,
  });

  bool get hasAttachment => attachmentUrl.trim().isNotEmpty;

  bool get hasImageAttachment {
    if (!hasAttachment) return false;
    final url = attachmentUrl.toLowerCase();
    return url.contains('/image/upload') ||
        url.endsWith('.png') ||
        url.endsWith('.jpg') ||
        url.endsWith('.jpeg') ||
        url.endsWith('.webp') ||
        url.endsWith('.gif') ||
        url.contains('.png?') ||
        url.contains('.jpg?') ||
        url.contains('.jpeg?') ||
        url.contains('.webp?');
  }

  factory UniversityAnnouncement.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    int asInt(dynamic value) {
      if (value is int) return value;
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    return UniversityAnnouncement(
      id: doc.id,
      title: data['title']?.toString().trim() ?? '',
      category: data['category']?.toString().trim().isNotEmpty == true
          ? data['category'].toString().trim()
          : AnnouncementCategory.general,
      content: data['content']?.toString().trim() ?? '',
      attachmentUrl: data['attachmentUrl']?.toString().trim() ?? '',
      universityId: data['universityId']?.toString() ?? '',
      authorId: data['authorId']?.toString() ?? '',
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      likesCount: asInt(data['likesCount']).clamp(0, 1 << 30),
      dislikesCount: asInt(data['dislikesCount']).clamp(0, 1 << 30),
      commentsCount: asInt(data['commentsCount']).clamp(0, 1 << 30),
    );
  }

  UniversityAnnouncement copyWith({
    int? likesCount,
    int? dislikesCount,
    int? commentsCount,
  }) {
    return UniversityAnnouncement(
      id: id,
      title: title,
      category: category,
      content: content,
      attachmentUrl: attachmentUrl,
      universityId: universityId,
      authorId: authorId,
      createdAt: createdAt,
      likesCount: likesCount ?? this.likesCount,
      dislikesCount: dislikesCount ?? this.dislikesCount,
      commentsCount: commentsCount ?? this.commentsCount,
    );
  }
}
