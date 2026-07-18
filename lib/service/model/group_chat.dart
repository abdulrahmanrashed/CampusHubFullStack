import 'package:cloud_firestore/cloud_firestore.dart';

/// Group chat types stored in Firestore `type` field.
abstract final class GroupType {
  static const friends = 'friends';
  static const study = 'study';
}

class GroupChat {
  final String id;
  final String name;
  final String type;
  final String adminId;
  final String imageUrl;
  final List<String> members;
  final List<String> bannedMembers;
  final bool isFrozen;
  final String lastMessage;
  final Timestamp lastMessageTime;
  final Timestamp createdAt;
  final String? universityId;
  final String? universityName;
  final String? major;
  final bool isPublic;

  const GroupChat({
    required this.id,
    required this.name,
    required this.type,
    required this.adminId,
    this.imageUrl = '',
    required this.members,
    required this.bannedMembers,
    required this.isFrozen,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.createdAt,
    this.universityId,
    this.universityName,
    this.major,
    this.isPublic = false,
  });

  bool get isStudyGroup => type == GroupType.study;
  bool get isFriendsGroup => type == GroupType.friends;

  bool isAdmin(String userId) => adminId == userId;
  bool isMember(String userId) => members.contains(userId);
  bool isBanned(String userId) => bannedMembers.contains(userId);

  bool canSendMessage(String userId) {
    if (!isMember(userId) || isBanned(userId)) return false;
    if (!isFrozen) return true;
    return isAdmin(userId);
  }

  factory GroupChat.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return GroupChat(
      id: doc.id,
      name: data['name']?.toString() ?? '',
      type: data['type']?.toString() ?? GroupType.friends,
      adminId: data['adminId']?.toString() ?? '',
      imageUrl: _resolveGroupImageUrl(data),
      members: _parseStringList(data['members']),
      bannedMembers: _parseStringList(data['bannedMembers']),
      isFrozen: data['isFrozen'] == true,
      lastMessage: data['lastMessage']?.toString() ?? '',
      lastMessageTime:
          data['lastMessageTime'] as Timestamp? ?? Timestamp.now(),
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      universityId: data['universityId']?.toString(),
      universityName: data['universityName']?.toString(),
      major: data['major']?.toString(),
      isPublic: data['isPublic'] == true,
    );
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).where((id) => id.isNotEmpty).toList();
  }

  static String _resolveGroupImageUrl(Map<String, dynamic> data) {
    final groupImageUrl = data['groupImageUrl']?.toString().trim() ?? '';
    if (groupImageUrl.isNotEmpty) return groupImageUrl;
    return data['imageUrl']?.toString().trim() ?? '';
  }
}
