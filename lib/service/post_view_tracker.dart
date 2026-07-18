import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Identifies a post for one-time-per-session view tracking.
class PostViewTarget {
  final String postId;
  final FeedItemSource source;
  final String authorId;
  final String? universityId;

  const PostViewTarget({
    required this.postId,
    required this.source,
    required this.authorId,
    this.universityId,
  });

  bool get isUniversity => source == FeedItemSource.university;

  String get sessionKey => isUniversity
      ? 'university:$universityId:$postId'
      : 'social:$authorId:$postId';

  factory PostViewTarget.social({
    required String postId,
    required String authorId,
  }) {
    return PostViewTarget(
      postId: postId,
      source: FeedItemSource.social,
      authorId: authorId,
    );
  }

  factory PostViewTarget.university({
    required String postId,
    required String authorId,
    required String universityId,
  }) {
    return PostViewTarget(
      postId: postId,
      source: FeedItemSource.university,
      authorId: authorId,
      universityId: universityId,
    );
  }
}

/// Tracks which posts were viewed in the current app session.
class PostViewTracker {
  PostViewTracker._();

  static final PostViewTracker instance = PostViewTracker._();

  final Set<String> _viewedSessionKeys = {};

  /// Returns `true` when a new view was recorded this session.
  Future<bool> recordViewIfNeeded(PostViewTarget target) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    // Do not count the author's own post view.
    if (currentUserId != null && currentUserId == target.authorId) {
      return false;
    }

    if (_viewedSessionKeys.contains(target.sessionKey)) {
      return false;
    }

    _viewedSessionKeys.add(target.sessionKey);

    try {
      if (target.isUniversity) {
        await DatabaseService.recordUniversityPostView(
          universityId: target.universityId!,
          postId: target.postId,
        );
      } else {
        await DatabaseService.recordSocialPostView(
          authorId: target.authorId,
          postId: target.postId,
        );
      }
      return true;
    } catch (_) {
      _viewedSessionKeys.remove(target.sessionKey);
      return false;
    }
  }

  void clearSession() => _viewedSessionKeys.clear();
}
