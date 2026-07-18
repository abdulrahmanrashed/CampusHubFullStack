import 'package:campushub/core/widgets/auto_direction_text.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Social and university post lifecycle: edit, delete, and media cleanup.
abstract final class PostService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> deletePost(FeedItem item) async {
    if (item.isUniversity) {
      await _deleteUniversityPost(item);
    } else {
      await _deleteSocialPost(item);
    }
  }

  static Future<void> updatePostText({
    required FeedItem item,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw StateError('Post text cannot be empty');
    }

    final updates = <String, dynamic>{
      'text': trimmed,
      'isEdited': true,
    };

    if (item.isUniversity) {
      await universityPostsRef
          .doc(item.universityId!)
          .collection('userPostsUniversity')
          .doc(item.id)
          .update(updates);
      return;
    }

    await postRef
        .doc(item.authorId)
        .collection('userPosts')
        .doc(item.id)
        .update(updates);

    final followerSnapshot = await followersRef
        .doc(item.authorId)
        .collection('Followers')
        .get();

    await Future.wait(
      followerSnapshot.docs.map(
        (follower) => feedRefs
            .doc(follower.id)
            .collection('userFeed')
            .doc(item.id)
            .update({'text': trimmed}),
      ),
    );
  }

  static Future<void> _deleteSocialPost(FeedItem item) async {
    final postDocRef =
        postRef.doc(item.authorId).collection('userPosts').doc(item.id);
    final postSnap = await postDocRef.get();
    final imageUrl = (postSnap.data()?['image'] as String?) ?? item.image;

    final followerSnapshot = await followersRef
        .doc(item.authorId)
        .collection('Followers')
        .get();

    await Future.wait([
      ...followerSnapshot.docs.map(
        (follower) => feedRefs
            .doc(follower.id)
            .collection('userFeed')
            .doc(item.id)
            .delete(),
      ),
      _deleteLikesForPost(item.id, isUniversity: false),
      _deleteCommentsForPost(item.id),
      _deleteCachedPostMedia(authorId: item.authorId, imageUrl: imageUrl),
      postDocRef.delete(),
    ]);
  }

  static Future<void> _deleteUniversityPost(FeedItem item) async {
    final postDocRef = universityPostsRef
        .doc(item.universityId!)
        .collection('userPostsUniversity')
        .doc(item.id);
    final postSnap = await postDocRef.get();
    final imageUrl = (postSnap.data()?['image'] as String?) ?? item.image;

    await Future.wait([
      _deleteLikesForPost(item.id, isUniversity: true),
      _deleteCommentsForPost(item.id),
      _deleteCachedPostMedia(authorId: item.authorId, imageUrl: imageUrl),
      postDocRef.delete(),
    ]);
  }

  static Future<void> _deleteLikesForPost(
    String postId, {
    required bool isUniversity,
  }) async {
    final parentRef = isUniversity ? likesUnRef.doc(postId) : likesRef.doc(postId);
    final likesCollection = isUniversity
        ? parentRef.collection('likes')
        : parentRef.collection('postLikes');

    final snapshot = await likesCollection.get();
    if (snapshot.docs.isNotEmpty) {
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    final parentSnap = await parentRef.get();
    if (parentSnap.exists) {
      await parentRef.delete();
    }
  }

  static Future<void> _deleteCommentsForPost(String postId) async {
    final snapshot = await _firestore
        .collection('comments')
        .where('postId', isEqualTo: postId)
        .get();

    if (snapshot.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  static Future<void> _deleteCachedPostMedia({
    required String authorId,
    required String imageUrl,
  }) async {
    if (imageUrl.trim().isEmpty) return;

    try {
      final snapshot = await usersRef
          .doc(authorId)
          .collection('posts')
          .where('imageUrl', isEqualTo: imageUrl)
          .get();

      await Future.wait(snapshot.docs.map((doc) => doc.reference.delete()));
    } catch (e) {
      print('Error cleaning cached post media: $e');
    }
  }

  /// Detect RTL for locally refreshed post body after edit.
  static bool isRtlText(String text) => isArabic(text);
}
