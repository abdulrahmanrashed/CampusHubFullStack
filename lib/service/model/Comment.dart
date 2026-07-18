import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  final String id;
  final String postId;
  final String userId;
  final String text;
  final Timestamp timestamp;
  final String? parentId;
  final String username;
  final String profilePicture;
  final int likesCount;

  const Comment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.text,
    required this.timestamp,
    this.parentId,
    required this.username,
    required this.profilePicture,
    this.likesCount = 0,
  });

  /// Top comments first: highest likes, then newest.
  static int compareByEngagement(Comment a, Comment b) {
    final likes = b.likesCount.compareTo(a.likesCount);
    if (likes != 0) return likes;
    return b.timestamp.compareTo(a.timestamp);
  }

  factory Comment.fromDoc(DocumentSnapshot commentDoc, DocumentSnapshot userDoc) {
    var name = 'User';
    var pfp = '';

    if (userDoc.exists) {
      final userData = userDoc.data() as Map<String, dynamic>;
      name = userData['name'] ?? 'User';
      pfp = userData['profilePicture'] ?? '';
    }

    return Comment.fromSnapshot(commentDoc, username: name, profilePicture: pfp);
  }

  factory Comment.fromSnapshot(
    DocumentSnapshot doc, {
    required String username,
    required String profilePicture,
  }) {
    final data = doc.data() as Map<String, dynamic>;
    return Comment(
      id: doc.id,
      postId: data['postId'] ?? '',
      userId: data['userId'] ?? '',
      text: data['text'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(),
      parentId: data['parentId'],
      username: username,
      profilePicture: profilePicture,
      likesCount: (data['likesCount'] as num?)?.toInt() ?? 0,
    );
  }

  Comment copyWith({
    int? likesCount,
  }) {
    return Comment(
      id: id,
      postId: postId,
      userId: userId,
      text: text,
      timestamp: timestamp,
      parentId: parentId,
      username: username,
      profilePicture: profilePicture,
      likesCount: likesCount ?? this.likesCount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'postId': postId,
      'userId': userId,
      'text': text,
      'timestamp': timestamp,
      'parentId': parentId,
      'likesCount': likesCount,
    };
  }
}
