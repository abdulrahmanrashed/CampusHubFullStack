import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campushub/core/utils/engagement_score.dart';
import 'package:intl/intl.dart' show Bidi;

class Post {
  String id;
  String authorId;
  String text;
  String image;
  Timestamp timestamp;
  int likes;
  int retweets;
  int viewsCount;
  int commentsCount;
  bool isRtlText;
  bool isEdited;
  double engagementScore;

  Post({
    required this.id,
    required this.authorId,
    required this.text,
    required this.image,
    required this.timestamp,
    required this.likes,
    required this.retweets,
    this.viewsCount = 0,
    this.commentsCount = 0,
    this.isRtlText = false,
    this.isEdited = false,
    double? engagementScore,
  }) : engagementScore = engagementScore ??
            EngagementScore.calculate(
              likesCount: likes,
              commentsCount: commentsCount,
              viewsCount: viewsCount,
            );

  factory Post.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final text = data['text'] ?? '';
    final likes = (data['likes'] as num?)?.toInt() ?? 0;
    final viewsCount = (data['viewsCount'] as num?)?.toInt() ?? 0;
    final commentsCount = (data['commentsCount'] as num?)?.toInt() ?? 0;
    return Post(
      id: doc.id,
      authorId: data['authorId'] ?? '',
      text: text,
      image: data['image'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(),
      likes: likes,
      retweets: (data['retweets'] as num?)?.toInt() ?? 0,
      viewsCount: viewsCount,
      commentsCount: commentsCount,
      isRtlText: Bidi.detectRtlDirectionality(text),
      isEdited: data['isEdited'] == true,
      engagementScore: EngagementScore.calculate(
        likesCount: likes,
        commentsCount: commentsCount,
        viewsCount: viewsCount,
      ),
    );
  }
}
