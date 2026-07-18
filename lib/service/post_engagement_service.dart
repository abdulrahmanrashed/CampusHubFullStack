import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Real-time like/save engagement synced via Firestore streams.
abstract final class PostEngagementService {
  static Stream<Set<String>> watchSavedPostIds(String currentUserId) {
    return usersRef.doc(currentUserId).snapshots().map((doc) {
      return DatabaseService.savedPostIdsFromUserDoc(doc).toSet();
    });
  }

  static Stream<bool> watchIsPostSaved({
    required String currentUserId,
    required String postId,
  }) {
    return watchSavedPostIds(currentUserId).map((ids) => ids.contains(postId));
  }

  static Stream<bool> watchIsPostLiked({
    required String currentUserId,
    required FeedItem item,
  }) {
    final likeRef = item.isUniversity
        ? likesUnRef.doc(item.id).collection('likes').doc(currentUserId)
        : likesRef.doc(item.id).collection('postLikes').doc(currentUserId);
    return likeRef.snapshots().map((doc) => doc.exists);
  }

  static Stream<int> watchPostLikesCount(FeedItem item) {
    final DocumentReference<Map<String, dynamic>> postDocRef;
    if (item.isUniversity) {
      postDocRef = universityPostsRef
          .doc(item.universityId!)
          .collection('userPostsUniversity')
          .doc(item.id);
    } else {
      postDocRef = postRef
          .doc(item.authorId)
          .collection('userPosts')
          .doc(item.id);
    }

    return postDocRef.snapshots().map((doc) {
      final data = doc.data();
      return (data?['likes'] as num?)?.toInt() ?? item.likes;
    });
  }

  static Future<void> toggleSave({
    required String postId,
    required String currentUserId,
  }) {
    return DatabaseService.toggleSavePost(postId, currentUserId);
  }

  static Future<void> toggleLike({
    required String currentUserId,
    required FeedItem item,
    required bool currentlyLiked,
  }) {
    if (item.isUniversity) {
      if (currentlyLiked) {
        return DatabaseService.unlikeUniversityPost(
          currentUserId,
          item.universityPost!,
        );
      }
      return DatabaseService.likeUniversityPost(
        currentUserId,
        item.universityPost!,
      );
    }

    if (currentlyLiked) {
      return DatabaseService.unlikePost(currentUserId, item.socialPost!);
    }
    return DatabaseService.likePost(currentUserId, item.socialPost!);
  }
}
