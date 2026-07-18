import 'package:campushub/service/model/Post.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum FeedItemSource { social, university }

/// Unified feed model for social posts and university posts.
class FeedItem {
  final String id;
  final String authorId;
  final String text;
  final String image;
  final Timestamp timestamp;
  final int likes;
  final int retweets;
  final int viewsCount;
  final int commentsCount;
  final bool isRtlText;
  final bool isEdited;
  final double engagementScore;
  final FeedItemSource source;
  final String? universityId;
  final Post? socialPost;
  final PostUniversity? universityPost;

  const FeedItem({
    required this.id,
    required this.authorId,
    required this.text,
    required this.image,
    required this.timestamp,
    required this.likes,
    required this.retweets,
    required this.viewsCount,
    required this.commentsCount,
    required this.isRtlText,
    this.isEdited = false,
    required this.engagementScore,
    required this.source,
    this.universityId,
    this.socialPost,
    this.universityPost,
  });

  bool get isUniversity => source == FeedItemSource.university;

  factory FeedItem.fromSocial(Post post) {
    return FeedItem(
      id: post.id,
      authorId: post.authorId,
      text: post.text,
      image: post.image,
      timestamp: post.timestamp,
      likes: post.likes,
      retweets: post.retweets,
      viewsCount: post.viewsCount,
      commentsCount: post.commentsCount,
      isRtlText: post.isRtlText,
      isEdited: post.isEdited,
      engagementScore: post.engagementScore,
      source: FeedItemSource.social,
      socialPost: post,
    );
  }

  factory FeedItem.fromUniversity(PostUniversity post) {
    return FeedItem(
      id: post.id,
      authorId: post.authorId,
      text: post.text,
      image: post.image,
      timestamp: post.timestamp,
      likes: post.likes,
      retweets: post.retweets,
      viewsCount: post.viewsCount,
      commentsCount: post.commentsCount,
      isRtlText: post.isRtlText,
      isEdited: post.isEdited,
      engagementScore: post.engagementScore,
      source: FeedItemSource.university,
      universityId: post.universityId,
      universityPost: post,
    );
  }
}
