import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoom {
  final String id;
  final List<String> participantIds;
  final String lastMessage;
  final Timestamp lastMessageTime;

  const ChatRoom({
    required this.id,
    required this.participantIds,
    required this.lastMessage,
    required this.lastMessageTime,
  });

  static Timestamp _parseTimestamp(dynamic value) {
    if (value == null) return Timestamp.now();
    if (value is Timestamp) return value;
    return Timestamp.now();
  }

  factory ChatRoom.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final participants = data['participantIds'];
    return ChatRoom(
      id: doc.id,
      participantIds: participants is List
          ? participants.map((e) => e.toString()).toList()
          : const [],
      lastMessage: data['lastMessage']?.toString() ?? '',
      lastMessageTime: _parseTimestamp(data['lastMessageTime']),
    );
  }

  String otherParticipantId(String currentUserId) {
    for (final id in participantIds) {
      if (id != currentUserId) return id;
    }
    return '';
  }
}
