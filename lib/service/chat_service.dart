import 'dart:io';

import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/StorageService.dart';
import 'package:campushub/service/model/chat_message.dart';
import 'package:campushub/service/model/chat_room.dart';
import 'package:campushub/service/model/group_chat.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatService {
  static String buildChatId(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  static Future<String> getOrCreateChat({
    required String currentUserId,
    required String otherUserId,
  }) async {
    if (currentUserId == otherUserId) {
      throw ArgumentError('Cannot create a chat with yourself.');
    }

    final chatId = buildChatId(currentUserId, otherUserId);
    final chatRef = chatsRef.doc(chatId);
    final snapshot = await chatRef.get();

    if (!snapshot.exists) {
      await chatRef.set({
        'participantIds': [currentUserId, otherUserId],
        'lastMessage': '',
        'lastMessageTime': FieldValue.serverTimestamp(),
      });
    }

    return chatId;
  }

  static List<ChatRoom> _mapChatSnapshot(QuerySnapshot snapshot) {
    final rooms = <ChatRoom>[];
    for (final doc in snapshot.docs) {
      try {
        rooms.add(ChatRoom.fromDoc(doc));
      } catch (e, stackTrace) {
        print('ChatRoom parse error (${doc.id}): $e');
        print(stackTrace);
      }
    }
    rooms.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
    return rooms;
  }

  /// Inbox stream for the current user.
  ///
  /// Filters by [participantIds] and sorts by [lastMessageTime] client-side so
  /// the inbox works even before the composite Firestore index is deployed.
  /// Once `firestore.indexes.json` is deployed, you may add `.orderBy` here.
  static Stream<List<ChatRoom>> watchUserChats(String currentUserId) {
    if (currentUserId.isEmpty) {
      print('watchUserChats called with empty currentUserId');
      return Stream.value(const []);
    }

    return FirebaseFirestore.instance
        .collection('chats')
        .where('participantIds', arrayContains: currentUserId)
        .snapshots()
        .map(_mapChatSnapshot)
        .handleError((Object error, StackTrace stackTrace) {
      print('Firestore Inbox Stream Error: $error');
      print(stackTrace);
    });
  }

  static Stream<List<ChatMessage>> watchMessages(String chatId) {
    return chatsRef
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      final messages = <ChatMessage>[];
      for (final doc in snapshot.docs) {
        try {
          messages.add(ChatMessage.fromDoc(doc));
        } catch (e) {
          print('ChatMessage parse error (${doc.id}): $e');
        }
      }
      return messages;
    });
  }

  static Future<void> sendMessage({
    required String chatId,
    required String senderId,
    String text = '',
    String? mediaUrl,
    String mediaType = MessageMediaType.text,
  }) async {
    final trimmed = text.trim();
    final isMediaMessage = mediaType != MessageMediaType.text;

    if (!isMediaMessage && trimmed.isEmpty) return;
    if (isMediaMessage && (mediaUrl == null || mediaUrl.isEmpty)) return;

    final messageText = switch (mediaType) {
      MessageMediaType.image => trimmed.isEmpty ? 'صورة' : trimmed,
      MessageMediaType.video => trimmed.isEmpty ? 'فيديو' : trimmed,
      _ => trimmed,
    };

    final lastMessage = switch (mediaType) {
      MessageMediaType.gif => '🎞️ GIF',
      MessageMediaType.sticker => '🧩 ملصق',
      MessageMediaType.image => 'صورة',
      MessageMediaType.video => 'فيديو',
      MessageMediaType.audio => '🎤 رسالة صوتية',
      _ => messageText,
    };

    final chatRef = chatsRef.doc(chatId);
    final messageRef = chatRef.collection('messages').doc();

    final batch = FirebaseFirestore.instance.batch();
    batch.set(messageRef, {
      'id': messageRef.id,
      'senderId': senderId,
      'text': messageText,
      'timestamp': FieldValue.serverTimestamp(),
      'status': MessageStatus.sent,
      'mediaType': mediaType,
      'mediaUrl': mediaUrl,
    });
    batch.update(chatRef, {
      'lastMessage': lastMessage,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await messageRef.update({'status': MessageStatus.delivered});
  }

  static Future<void> sendMediaMessage({
    required String chatId,
    required String senderId,
    required File file,
    required String mediaType,
  }) async {
    if (mediaType != MessageMediaType.image &&
        mediaType != MessageMediaType.video) {
      throw ArgumentError('mediaType must be image or video');
    }

    final mediaUrl = mediaType == MessageMediaType.video
        ? await CloudinaryService.uploadVideoToCloudinary(file)
        : await CloudinaryService.uploadImageToCloudinary(file);

    final label =
        mediaType == MessageMediaType.image ? 'صورة' : 'فيديو';

    await sendMessage(
      chatId: chatId,
      senderId: senderId,
      text: label,
      mediaUrl: mediaUrl,
      mediaType: mediaType,
    );
  }

  static Future<String> uploadChatAudio({
    required File audioFile,
    required String chatId,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = storageRef.child('chat_audios/$chatId/$timestamp.m4a');
    await ref.putFile(audioFile);
    return ref.getDownloadURL();
  }

  static Future<void> sendAudioMessage({
    required String chatId,
    required String senderId,
    required File audioFile,
    required int durationSeconds,
  }) async {
    if (durationSeconds < 1) {
      throw ArgumentError('Audio message is too short.');
    }

    final audioUrl = await uploadChatAudio(
      audioFile: audioFile,
      chatId: chatId,
    );

    final chatRef = chatsRef.doc(chatId);
    final messageRef = chatRef.collection('messages').doc();

    final batch = FirebaseFirestore.instance.batch();
    batch.set(messageRef, {
      'id': messageRef.id,
      'senderId': senderId,
      'text': 'رسالة صوتية',
      'messageType': MessageType.audio,
      'audioUrl': audioUrl,
      'duration': durationSeconds,
      'timestamp': FieldValue.serverTimestamp(),
      'status': MessageStatus.sent,
      'mediaType': MessageMediaType.audio,
      'mediaUrl': audioUrl,
    });
    batch.update(chatRef, {
      'lastMessage': '🎤 رسالة صوتية',
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await messageRef.update({'status': MessageStatus.delivered});
  }

  /// Shares post / frankly / rating into a direct chat.
  static Future<void> sendShareableToChat({
    required String chatId,
    required String senderId,
    required ShareableContent content,
  }) async {
    final chatRef = chatsRef.doc(chatId);
    final messageRef = chatRef.collection('messages').doc();

    final batch = FirebaseFirestore.instance.batch();
    batch.set(messageRef, {
      'id': messageRef.id,
      'senderId': senderId,
      'messageType': content.messageType,
      'timestamp': FieldValue.serverTimestamp(),
      'status': MessageStatus.sent,
      ...content.toMessageFields(),
    });
    batch.update(chatRef, {
      'lastMessage': content.lastMessagePreview,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await messageRef.update({'status': MessageStatus.delivered});
  }

  /// Shares post / frankly / rating into a group chat.
  static Future<void> sendShareableToGroup({
    required String groupId,
    required String senderId,
    required ShareableContent content,
    String? senderName,
  }) async {
    final groupSnap = await groupsRef.doc(groupId).get();
    if (!groupSnap.exists) {
      throw StateError('Group not found.');
    }

    final group = GroupChat.fromDoc(groupSnap);
    if (!group.canSendMessage(senderId)) {
      throw StateError('لا يمكنك إرسال رسائل في هذا الجروب حالياً.');
    }

    final groupRef = groupsRef.doc(groupId);
    final messageRef = groupRef.collection('messages').doc();

    final resolvedSenderName = senderName?.trim().isNotEmpty == true
        ? senderName!.trim()
        : await _resolveSenderDisplayName(senderId);

    final batch = FirebaseFirestore.instance.batch();
    batch.set(messageRef, {
      'id': messageRef.id,
      'senderId': senderId,
      'senderName': resolvedSenderName,
      'messageType': content.messageType,
      'timestamp': FieldValue.serverTimestamp(),
      'status': MessageStatus.sent,
      ...content.toMessageFields(),
    });
    batch.update(groupRef, {
      'lastMessage': content.lastMessagePreview,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await messageRef.update({'status': MessageStatus.delivered});
  }

  /// Back-compat helpers for university posts / announcements.
  static Future<void> sendSharedPostToChat({
    required String chatId,
    required String senderId,
    required SharedPostPayload sharedPost,
  }) {
    return sendShareableToChat(
      chatId: chatId,
      senderId: senderId,
      content: sharedPost,
    );
  }

  static Future<void> sendSharedPostToGroup({
    required String groupId,
    required String senderId,
    required SharedPostPayload sharedPost,
    String? senderName,
  }) {
    return sendShareableToGroup(
      groupId: groupId,
      senderId: senderId,
      content: sharedPost,
      senderName: senderName,
    );
  }

  /// Marks incoming messages from [otherUserId] as read when the chat is open.
  static Future<void> markMessagesAsRead({
    required String chatId,
    required String currentUserId,
    required String otherUserId,
  }) async {
    if (currentUserId == otherUserId) return;

    try {
      final snapshot = await chatsRef
          .doc(chatId)
          .collection('messages')
          .where('senderId', isEqualTo: otherUserId)
          .get();

      final batch = FirebaseFirestore.instance.batch();
      var hasUpdates = false;

      for (final doc in snapshot.docs) {
        final status =
            doc.data()['status']?.toString() ?? MessageStatus.sent;
        if (status != MessageStatus.read) {
          batch.update(doc.reference, {'status': MessageStatus.read});
          hasUpdates = true;
        }
      }

      if (hasUpdates) {
        await batch.commit();
      }
    } catch (e) {
      print('markMessagesAsRead error: $e');
    }
  }

  static bool _isUserMuted(Map<String, dynamic>? data, String userId) {
    final muted = data?['mutedByUserIds'];
    if (muted is! List) return false;
    return muted.contains(userId);
  }

  static Stream<bool> watchChatMuted(String chatId, String userId) {
    return chatsRef.doc(chatId).snapshots().map((doc) {
      final data = doc.data();
      return _isUserMuted(data, userId);
    });
  }

  static Future<bool> isChatMuted(String chatId, String userId) async {
    final doc = await chatsRef.doc(chatId).get();
    return _isUserMuted(doc.data(), userId);
  }

  /// Toggles mute for [userId] on this chat. Returns the new muted state.
  static Future<bool> toggleMuteChat(String chatId, String userId) async {
    final isMuted = await isChatMuted(chatId, userId);
    final ref = chatsRef.doc(chatId);

    if (isMuted) {
      await ref.update({
        'mutedByUserIds': FieldValue.arrayRemove([userId]),
      });
      return false;
    }

    await ref.update({
      'mutedByUserIds': FieldValue.arrayUnion([userId]),
    });
    return true;
  }

  // ── Group chat ─────────────────────────────────────────────────────────────

  static List<GroupChat> _mapGroupSnapshot(QuerySnapshot snapshot) {
    final groups = <GroupChat>[];
    for (final doc in snapshot.docs) {
      try {
        groups.add(GroupChat.fromDoc(doc));
      } catch (e) {
        print('GroupChat parse error (${doc.id}): $e');
      }
    }
    groups.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
    return groups;
  }

  static Stream<List<GroupChat>> watchUserGroups(String currentUserId) {
    if (currentUserId.isEmpty) return Stream.value(const []);

    return groupsRef
        .where('members', arrayContains: currentUserId)
        .snapshots()
        .map(_mapGroupSnapshot)
        .handleError((Object error, StackTrace stackTrace) {
      print('Firestore Groups Stream Error: $error');
      print(stackTrace);
    });
  }

  static Stream<GroupChat?> watchGroup(String groupId) {
    return groupsRef.doc(groupId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return GroupChat.fromDoc(doc);
    });
  }

  /// Public study groups for [universityId].
  ///
  /// When [searchQuery] is set, matches groups whose `name` or `major` fall in
  /// the prefix text range (`>= query` and `<= query + \uf8ff`), or contain
  /// the query as a partial substring (case-insensitive).
  static Stream<List<GroupChat>> searchPublicStudyGroups({
    required String universityId,
    String? searchQuery,
    @Deprecated('Use searchQuery instead') String? majorQuery,
  }) {
    if (universityId.isEmpty) return Stream.value(const []);

    final query = (searchQuery ?? majorQuery)?.trim() ?? '';

    return groupsRef
        .where('type', isEqualTo: GroupType.study)
        .where('universityId', isEqualTo: universityId)
        .snapshots()
        .map((snapshot) => filterGroupsBySearch(_mapGroupSnapshot(snapshot), query));
  }

  /// Filters [groups] by prefix/partial match on `name` or `major`.
  ///
  /// Prefers the Firestore-style text range
  /// (`>= query` and `<= query + \uf8ff`), with a case-insensitive
  /// `contains` fallback for mid-string matches.
  static List<GroupChat> filterGroupsBySearch(
    List<GroupChat> groups,
    String searchQuery,
  ) {
    final query = searchQuery.trim();
    if (query.isEmpty) return groups;

    final lower = query.toLowerCase();
    final end = '$lower\uf8ff';

    bool matches(String value) {
      final v = value.toLowerCase();
      final inPrefixRange = v.compareTo(lower) >= 0 && v.compareTo(end) <= 0;
      return inPrefixRange || v.contains(lower);
    }

    return groups
        .where((group) => matches(group.name) || matches(group.major ?? ''))
        .toList();
  }

  static Stream<List<ChatMessage>> watchGroupMessages(String groupId) {
    return groupsRef
        .doc(groupId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      final messages = <ChatMessage>[];
      for (final doc in snapshot.docs) {
        try {
          messages.add(ChatMessage.fromDoc(doc));
        } catch (e) {
          print('Group message parse error (${doc.id}): $e');
        }
      }
      return messages;
    });
  }

  /// Creates a friends or study group. Study groups auto-attach admin university.
  static Future<String> createGroup({
    required String adminId,
    required String name,
    required String type,
    String? major,
    List<String>? initialMembers,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Group name cannot be empty.');
    }
    if (type != GroupType.friends && type != GroupType.study) {
      throw ArgumentError('Invalid group type: $type');
    }

    final members = <String>{adminId};
    if (initialMembers != null) {
      for (final id in initialMembers) {
        if (id.isNotEmpty && id != adminId) members.add(id);
      }
    }

    final groupData = <String, dynamic>{
      'name': trimmedName,
      'type': type,
      'adminId': adminId,
      'members': members.toList(),
      'bannedMembers': <String>[],
      'isFrozen': false,
      'groupImageUrl': '',
      'lastMessage': '',
      'lastMessageTime': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'isPublic': type == GroupType.study,
    };

    if (type == GroupType.study) {
      final trimmedMajor = major?.trim() ?? '';
      if (trimmedMajor.isEmpty) {
        throw ArgumentError('Major is required for study groups.');
      }

      final userDoc = await usersRef.doc(adminId).get();
      final userData = userDoc.data() ?? {};
      final universityId = userData['universityId']?.toString() ?? '';
      final universityName = userData['university_n']?.toString() ?? '';

      if (universityId.isEmpty) {
        throw StateError(
          'يرجى تحديد جامعتك في الملف الشخصي قبل إنشاء جروب دراسة.',
        );
      }

      groupData['major'] = trimmedMajor;
      groupData['universityId'] = universityId;
      groupData['universityName'] = universityName;
    }

    final doc = await groupsRef.add(groupData);
    await doc.update({'id': doc.id});
    return doc.id;
  }

  static Future<void> toggleFreezeGroup(String groupId, bool freeze) async {
    await groupsRef.doc(groupId).update({'isFrozen': freeze});
  }

  static Future<void> banUserFromGroup(String groupId, String userId) async {
    final ref = groupsRef.doc(groupId);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      throw StateError('Group not found.');
    }

    final group = GroupChat.fromDoc(snapshot);
    if (group.adminId == userId) {
      throw StateError('Cannot ban the group admin.');
    }

    await ref.update({
      'members': FieldValue.arrayRemove([userId]),
      'bannedMembers': FieldValue.arrayUnion([userId]),
    });
  }

  static Future<void> updateGroupInfo(
    String groupId, {
    String? newName,
    String? newImageUrl,
  }) async {
    final updates = <String, dynamic>{};
    if (newName != null) {
      final trimmed = newName.trim();
      if (trimmed.isEmpty) {
        throw ArgumentError('Group name cannot be empty.');
      }
      updates['name'] = trimmed;
    }
    if (newImageUrl != null) {
      updates['groupImageUrl'] = newImageUrl.trim();
    }
    if (updates.isEmpty) return;
    await groupsRef.doc(groupId).update(updates);
  }

  static Future<void> addMembersToGroup(
    String groupId,
    List<String> newUserIds,
  ) async {
    if (newUserIds.isEmpty) return;

    final ref = groupsRef.doc(groupId);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      throw StateError('Group not found.');
    }

    final group = GroupChat.fromDoc(snapshot);
    final toAdd = newUserIds
        .where(
          (id) =>
              id.isNotEmpty &&
              !group.members.contains(id) &&
              !group.bannedMembers.contains(id),
        )
        .toList();

    if (toAdd.isEmpty) return;

    await ref.update({
      'members': FieldValue.arrayUnion(toAdd),
    });
  }

  /// Uploads a group icon via Cloudinary (same pipeline as profile/post images).
  static Future<String> uploadGroupImage(File imageFile, String groupId) async {
    return CloudinaryService.uploadImageToCloudinary(imageFile);
  }

  static Future<void> joinPublicGroup(String groupId, String userId) async {
    final ref = groupsRef.doc(groupId);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      throw StateError('Group not found.');
    }

    final group = GroupChat.fromDoc(snapshot);
    if (group.type != GroupType.study) {
      throw StateError('Only public study groups can be joined.');
    }
    if (group.isBanned(userId)) {
      throw StateError('You are banned from this group.');
    }
    if (group.isMember(userId)) return;

    final userDoc = await usersRef.doc(userId).get();
    final userUniversityId = userDoc.data()?['universityId']?.toString() ?? '';
    if (userUniversityId.isEmpty ||
        userUniversityId != (group.universityId ?? '')) {
      throw StateError('يمكنك الانضمام فقط لجروبات جامعتك.');
    }

    await ref.update({
      'members': FieldValue.arrayUnion([userId]),
    });
  }

  static Future<void> sendGroupMessage({
    required String groupId,
    required String senderId,
    String text = '',
    String? mediaUrl,
    String mediaType = MessageMediaType.text,
    String? senderName,
  }) async {
    final groupSnap = await groupsRef.doc(groupId).get();
    if (!groupSnap.exists) {
      throw StateError('Group not found.');
    }

    final group = GroupChat.fromDoc(groupSnap);
    if (!group.canSendMessage(senderId)) {
      throw StateError('لا يمكنك إرسال رسائل في هذا الجروب حالياً.');
    }

    final trimmed = text.trim();
    final isMediaMessage = mediaType != MessageMediaType.text;

    if (!isMediaMessage && trimmed.isEmpty) return;
    if (isMediaMessage && (mediaUrl == null || mediaUrl.isEmpty)) return;

    final messageText = switch (mediaType) {
      MessageMediaType.image => trimmed.isEmpty ? 'صورة' : trimmed,
      MessageMediaType.video => trimmed.isEmpty ? 'فيديو' : trimmed,
      _ => trimmed,
    };

    final lastMessage = switch (mediaType) {
      MessageMediaType.gif => '🎞️ GIF',
      MessageMediaType.sticker => '🧩 ملصق',
      MessageMediaType.image => 'صورة',
      MessageMediaType.video => 'فيديو',
      MessageMediaType.audio => '🎤 رسالة صوتية',
      _ => messageText,
    };

    final groupRef = groupsRef.doc(groupId);
    final messageRef = groupRef.collection('messages').doc();

    final resolvedSenderName = senderName?.trim().isNotEmpty == true
        ? senderName!.trim()
        : await _resolveSenderDisplayName(senderId);

    final batch = FirebaseFirestore.instance.batch();
    batch.set(messageRef, {
      'id': messageRef.id,
      'senderId': senderId,
      'senderName': resolvedSenderName,
      'text': messageText,
      'timestamp': FieldValue.serverTimestamp(),
      'status': MessageStatus.sent,
      'mediaType': mediaType,
      'mediaUrl': mediaUrl,
    });
    batch.update(groupRef, {
      'lastMessage': lastMessage,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await messageRef.update({'status': MessageStatus.delivered});
  }

  static Future<void> sendGroupMediaMessage({
    required String groupId,
    required String senderId,
    required File file,
    required String mediaType,
  }) async {
    if (mediaType != MessageMediaType.image &&
        mediaType != MessageMediaType.video) {
      throw ArgumentError('mediaType must be image or video');
    }

    final mediaUrl = mediaType == MessageMediaType.video
        ? await CloudinaryService.uploadVideoToCloudinary(file)
        : await CloudinaryService.uploadImageToCloudinary(file);

    final label =
        mediaType == MessageMediaType.image ? 'صورة' : 'فيديو';

    await sendGroupMessage(
      groupId: groupId,
      senderId: senderId,
      text: label,
      mediaUrl: mediaUrl,
      mediaType: mediaType,
    );
  }

  static Future<String> uploadGroupAudio({
    required File audioFile,
    required String groupId,
  }) async {
    return uploadChatAudio(audioFile: audioFile, chatId: groupId);
  }

  static Future<void> sendGroupAudioMessage({
    required String groupId,
    required String senderId,
    required File audioFile,
    required int durationSeconds,
    String? senderName,
  }) async {
    if (durationSeconds < 1) {
      throw ArgumentError('Audio message is too short.');
    }

    final groupSnap = await groupsRef.doc(groupId).get();
    if (!groupSnap.exists) {
      throw StateError('Group not found.');
    }

    final group = GroupChat.fromDoc(groupSnap);
    if (!group.canSendMessage(senderId)) {
      throw StateError('لا يمكنك إرسال رسائل في هذا الجروب حالياً.');
    }

    final audioUrl = await uploadGroupAudio(
      audioFile: audioFile,
      groupId: groupId,
    );

    final resolvedSenderName = senderName?.trim().isNotEmpty == true
        ? senderName!.trim()
        : await _resolveSenderDisplayName(senderId);

    final groupRef = groupsRef.doc(groupId);
    final messageRef = groupRef.collection('messages').doc();

    final batch = FirebaseFirestore.instance.batch();
    batch.set(messageRef, {
      'id': messageRef.id,
      'senderId': senderId,
      'senderName': resolvedSenderName,
      'text': 'رسالة صوتية',
      'messageType': MessageType.audio,
      'audioUrl': audioUrl,
      'duration': durationSeconds,
      'timestamp': FieldValue.serverTimestamp(),
      'status': MessageStatus.sent,
      'mediaType': MessageMediaType.audio,
      'mediaUrl': audioUrl,
    });
    batch.update(groupRef, {
      'lastMessage': '🎤 رسالة صوتية',
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await messageRef.update({'status': MessageStatus.delivered});
  }

  static Future<String> _resolveSenderDisplayName(String senderId) async {
    if (senderId.isEmpty) return 'عضو';
    try {
      final doc = await usersRef.doc(senderId).get();
      if (!doc.exists) return 'عضو';
      final name = doc.data()?['name']?.toString().trim() ?? '';
      return name.isNotEmpty ? name : 'عضو';
    } catch (_) {
      return 'عضو';
    }
  }
}
