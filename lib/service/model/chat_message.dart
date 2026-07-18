import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class MessageStatus {
  static const String sent = 'sent';
  static const String delivered = 'delivered';
  static const String read = 'read';
}

abstract final class MessageMediaType {
  static const String text = 'text';
  static const String image = 'image';
  static const String video = 'video';
  static const String gif = 'gif';
  static const String sticker = 'sticker';
  static const String audio = 'audio';
}

abstract final class MessageType {
  static const String text = 'text';
  static const String audio = 'audio';
  static const String sharedPost = 'shared_post';
  static const String sharedFrankly = 'shared_frankly';
  static const String sharedRating = 'shared_rating';
}

abstract final class SharedContentKind {
  static const String socialPost = 'social_post';
  static const String universityPost = 'university_post';
  static const String announcement = 'announcement';
}

/// Content that can be sent through the in-app share-to-chat sheet.
abstract class ShareableContent {
  String get messageType;
  String get sheetSubtitle;
  String get lastMessagePreview;

  /// Extra Firestore fields (no senderId / timestamp / id).
  Map<String, dynamic> toMessageFields();
}

class SharedPostPayload implements ShareableContent {
  final String postId;
  final String postTitle;
  final String postSender;
  final String postImage;
  final String contentKind;
  final String? postAuthorId;
  final String? universityId;

  const SharedPostPayload({
    required this.postId,
    required this.postTitle,
    required this.postSender,
    this.postImage = '',
    this.contentKind = SharedContentKind.universityPost,
    this.postAuthorId,
    this.universityId,
  });

  @override
  String get messageType => MessageType.sharedPost;

  @override
  String get sheetSubtitle =>
      postTitle.trim().isEmpty ? 'منشور مشارك' : postTitle.trim();

  @override
  String get lastMessagePreview => '↗️ منشور مشارك';

  Map<String, dynamic> toMap() {
    return {
      'postId': postId,
      'postTitle': postTitle,
      'postSender': postSender,
      'postImage': postImage,
      'contentKind': contentKind,
      if (postAuthorId != null && postAuthorId!.isNotEmpty)
        'postAuthorId': postAuthorId,
      if (universityId != null && universityId!.isNotEmpty)
        'universityId': universityId,
    };
  }

  @override
  Map<String, dynamic> toMessageFields() {
    return {
      'text': sheetSubtitle,
      'mediaType': MessageMediaType.text,
      'mediaUrl': postImage.isNotEmpty ? postImage : null,
      'postId': postId,
      'postTitle': postTitle,
      'postSender': postSender,
      'postImage': postImage,
      'contentKind': contentKind,
      if (postAuthorId != null && postAuthorId!.isNotEmpty)
        'postAuthorId': postAuthorId,
      if (universityId != null && universityId!.isNotEmpty)
        'universityId': universityId,
      'sharedPost': toMap(),
    };
  }

  factory SharedPostPayload.fromMap(Map<String, dynamic> data) {
    return SharedPostPayload(
      postId: data['postId']?.toString() ?? '',
      postTitle: data['postTitle']?.toString() ?? '',
      postSender: data['postSender']?.toString() ?? '',
      postImage: data['postImage']?.toString() ?? '',
      contentKind: data['contentKind']?.toString() ??
          SharedContentKind.universityPost,
      postAuthorId: data['postAuthorId']?.toString(),
      universityId: data['universityId']?.toString(),
    );
  }
}

/// Anonymous frankly share — never includes author identity.
class SharedFranklyPayload implements ShareableContent {
  final String franklyText;
  final String? franklyId;
  final String? universityId;

  const SharedFranklyPayload({
    required this.franklyText,
    this.franklyId,
    this.universityId,
  });

  @override
  String get messageType => MessageType.sharedFrankly;

  @override
  String get sheetSubtitle {
    final t = franklyText.trim();
    if (t.isEmpty) return 'رسالة صراحة';
    return t.length > 80 ? '${t.substring(0, 80)}…' : t;
  }

  @override
  String get lastMessagePreview => '👻 رسالة صراحة';

  Map<String, dynamic> toMap() {
    return {
      'franklyText': franklyText,
      if (franklyId != null && franklyId!.isNotEmpty) 'franklyId': franklyId,
      if (universityId != null && universityId!.isNotEmpty)
        'universityId': universityId,
    };
  }

  @override
  Map<String, dynamic> toMessageFields() {
    return {
      'text': sheetSubtitle,
      'mediaType': MessageMediaType.text,
      'franklyText': franklyText,
      if (franklyId != null && franklyId!.isNotEmpty) 'franklyId': franklyId,
      if (universityId != null && universityId!.isNotEmpty)
        'universityId': universityId,
      'sharedFrankly': toMap(),
    };
  }

  factory SharedFranklyPayload.fromMap(Map<String, dynamic> data) {
    return SharedFranklyPayload(
      franklyText: data['franklyText']?.toString() ?? '',
      franklyId: data['franklyId']?.toString(),
      universityId: data['universityId']?.toString(),
    );
  }
}

class SharedRatingPayload implements ShareableContent {
  final String profName;
  final String courseName;
  final int rating;
  final String reviewText;
  final String? reviewId;
  final String? universityId;

  const SharedRatingPayload({
    required this.profName,
    required this.courseName,
    required this.rating,
    required this.reviewText,
    this.reviewId,
    this.universityId,
  });

  @override
  String get messageType => MessageType.sharedRating;

  @override
  String get sheetSubtitle {
    final name = profName.trim().isEmpty ? 'دكتور' : profName.trim();
    return 'تقييم · $name';
  }

  @override
  String get lastMessagePreview => '⭐ تقييم دكتور';

  Map<String, dynamic> toMap() {
    return {
      'profName': profName,
      'courseName': courseName,
      'rating': rating,
      'reviewText': reviewText,
      if (reviewId != null && reviewId!.isNotEmpty) 'reviewId': reviewId,
      if (universityId != null && universityId!.isNotEmpty)
        'universityId': universityId,
    };
  }

  @override
  Map<String, dynamic> toMessageFields() {
    return {
      'text': sheetSubtitle,
      'mediaType': MessageMediaType.text,
      'profName': profName,
      'courseName': courseName,
      'rating': rating,
      'reviewText': reviewText,
      if (reviewId != null && reviewId!.isNotEmpty) 'reviewId': reviewId,
      if (universityId != null && universityId!.isNotEmpty)
        'universityId': universityId,
      'sharedRating': toMap(),
    };
  }

  factory SharedRatingPayload.fromMap(Map<String, dynamic> data) {
    final raw = data['rating'];
    final stars = raw is int
        ? raw
        : int.tryParse(raw?.toString() ?? '') ?? 0;
    return SharedRatingPayload(
      profName: data['profName']?.toString() ?? '',
      courseName: data['courseName']?.toString() ?? '',
      rating: stars.clamp(0, 5),
      reviewText: data['reviewText']?.toString() ?? '',
      reviewId: data['reviewId']?.toString(),
      universityId: data['universityId']?.toString(),
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String? senderName;
  final String text;
  final Timestamp timestamp;
  final String status;
  final String? mediaUrl;
  final String mediaType;
  final String messageType;
  final String? audioUrl;
  final int durationSeconds;
  final SharedPostPayload? sharedPost;
  final SharedFranklyPayload? sharedFrankly;
  final SharedRatingPayload? sharedRating;

  const ChatMessage({
    required this.id,
    required this.senderId,
    this.senderName,
    required this.text,
    required this.timestamp,
    this.status = MessageStatus.sent,
    this.mediaUrl,
    this.mediaType = MessageMediaType.text,
    this.messageType = MessageType.text,
    this.audioUrl,
    this.durationSeconds = 0,
    this.sharedPost,
    this.sharedFrankly,
    this.sharedRating,
  });

  bool get isText =>
      messageType == MessageType.text && mediaType == MessageMediaType.text;
  bool get isImage => mediaType == MessageMediaType.image;
  bool get isVideo => mediaType == MessageMediaType.video;
  bool get isGif => mediaType == MessageMediaType.gif;
  bool get isSticker => mediaType == MessageMediaType.sticker;
  bool get isAudio =>
      messageType == MessageType.audio || mediaType == MessageMediaType.audio;
  bool get isSharedPost => messageType == MessageType.sharedPost;
  bool get isSharedFrankly => messageType == MessageType.sharedFrankly;
  bool get isSharedRating => messageType == MessageType.sharedRating;
  bool get isSharedContent =>
      isSharedPost || isSharedFrankly || isSharedRating;
  bool get isGifOrSticker => isGif || isSticker;
  bool get hasMedia => mediaUrl != null && mediaUrl!.isNotEmpty;

  String? get playbackUrl {
    if (isAudio) {
      final url = audioUrl ?? mediaUrl;
      return url != null && url.isNotEmpty ? url : null;
    }
    return hasMedia ? mediaUrl : null;
  }

  static Timestamp _parseTimestamp(dynamic value) {
    if (value == null) return Timestamp.now();
    if (value is Timestamp) return value;
    return Timestamp.now();
  }

  static String _parseStatus(dynamic value) {
    final status = value?.toString() ?? MessageStatus.sent;
    if (status == MessageStatus.delivered || status == MessageStatus.read) {
      return status;
    }
    return MessageStatus.sent;
  }

  static String _parseMediaType(dynamic value) {
    final type = value?.toString() ?? MessageMediaType.text;
    switch (type) {
      case MessageMediaType.image:
      case MessageMediaType.video:
      case MessageMediaType.gif:
      case MessageMediaType.sticker:
      case MessageMediaType.audio:
        return type;
      default:
        return MessageMediaType.text;
    }
  }

  static String _parseMessageType(Map<String, dynamic> data) {
    final explicit = data['messageType']?.toString();
    switch (explicit) {
      case MessageType.audio:
        return MessageType.audio;
      case MessageType.sharedPost:
        return MessageType.sharedPost;
      case MessageType.sharedFrankly:
        return MessageType.sharedFrankly;
      case MessageType.sharedRating:
        return MessageType.sharedRating;
    }
    if (_parseMediaType(data['mediaType']) == MessageMediaType.audio) {
      return MessageType.audio;
    }
    return MessageType.text;
  }

  static Map<String, dynamic>? _asStringKeyedMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static SharedPostPayload? _parseSharedPost(Map<String, dynamic> data) {
    if (_parseMessageType(data) != MessageType.sharedPost) return null;

    final nested = _asStringKeyedMap(data['sharedPost']);
    if (nested != null) return SharedPostPayload.fromMap(nested);
    if (data['postId'] != null) return SharedPostPayload.fromMap(data);
    return null;
  }

  static SharedFranklyPayload? _parseSharedFrankly(Map<String, dynamic> data) {
    if (_parseMessageType(data) != MessageType.sharedFrankly) return null;

    final nested = _asStringKeyedMap(data['sharedFrankly']);
    if (nested != null) return SharedFranklyPayload.fromMap(nested);
    if (data['franklyText'] != null) {
      return SharedFranklyPayload.fromMap(data);
    }
    return null;
  }

  static SharedRatingPayload? _parseSharedRating(Map<String, dynamic> data) {
    if (_parseMessageType(data) != MessageType.sharedRating) return null;

    final nested = _asStringKeyedMap(data['sharedRating']);
    if (nested != null) return SharedRatingPayload.fromMap(nested);
    if (data['profName'] != null || data['rating'] != null) {
      return SharedRatingPayload.fromMap(data);
    }
    return null;
  }

  factory ChatMessage.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final mediaUrl = data['mediaUrl']?.toString();
    final audioUrl = data['audioUrl']?.toString();
    final senderName = data['senderName']?.toString();
    final messageType = _parseMessageType(data);
    final resolvedAudioUrl = audioUrl != null && audioUrl.isNotEmpty
        ? audioUrl
        : (messageType == MessageType.audio ? mediaUrl : null);

    return ChatMessage(
      id: data['id']?.toString() ?? doc.id,
      senderId: data['senderId']?.toString() ?? '',
      senderName:
          senderName != null && senderName.isNotEmpty ? senderName : null,
      text: data['text']?.toString() ?? '',
      timestamp: _parseTimestamp(data['timestamp']),
      status: _parseStatus(data['status']),
      mediaUrl: mediaUrl != null && mediaUrl.isNotEmpty ? mediaUrl : null,
      mediaType: _parseMediaType(data['mediaType']),
      messageType: messageType,
      audioUrl: resolvedAudioUrl != null && resolvedAudioUrl.isNotEmpty
          ? resolvedAudioUrl
          : null,
      durationSeconds: (data['duration'] as num?)?.toInt() ?? 0,
      sharedPost: _parseSharedPost(data),
      sharedFrankly: _parseSharedFrankly(data),
      sharedRating: _parseSharedRating(data),
    );
  }
}
