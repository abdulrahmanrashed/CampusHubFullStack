import 'package:campushub/core/constants/firestore_constants.dart';
import 'package:campushub/core/models/paginated_result.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/Comment.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:campushub/service/model/Frankly.dart';
import 'package:campushub/service/model/Post.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:campushub/service/model/University.dart';
import 'package:campushub/service/model/UploadPdf.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:campushub/service/model/Major.dart';
import 'package:campushub/service/model/professor_review.dart';
import 'package:campushub/service/model/university_announcement.dart';
import 'package:campushub/service/model/university_file.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum FollowOutcome {
  followed,
  requested,
  alreadyFollowing,
  alreadyRequested,
}

class DatabaseService {
  static Future<void> addNotInterestedAuthor({
    required String currentUserId,
    required String authorId,
  }) async {
    await usersRef.doc(currentUserId).set({
      'notInterestedAuthors': FieldValue.arrayUnion([authorId]),
    }, SetOptions(merge: true));
  }

  static Future<void> addBlockedUser({
    required String currentUserId,
    required String blockedUserId,
  }) async {
    await usersRef.doc(currentUserId).set({
      'blockedUsers': FieldValue.arrayUnion([blockedUserId]),
    }, SetOptions(merge: true));
  }

  static List<String> _parseSavedPostIds(Map<String, dynamic>? data) {
    final raw = data?['savedPosts'];
    if (raw is! List) return const [];

    final seen = <String>{};
    final ids = <String>[];
    for (final entry in raw) {
      final id = entry?.toString().trim() ?? '';
      if (id.isEmpty || seen.contains(id)) continue;
      seen.add(id);
      ids.add(id);
    }
    return ids;
  }

  static List<String> savedPostIdsFromUserDoc(DocumentSnapshot userDoc) {
    return _parseSavedPostIds(userDoc.data() as Map<String, dynamic>?);
  }

  static UserModel placeholderUser(String userId) {
    return UserModel(
      id: userId,
      name: 'مستخدم',
      profilePicture: '',
      email: '',
      bio: '',
      university_n: '',
    );
  }

  static Future<Map<String, UserModel>> fetchUsersByIds(
    Set<String> userIds,
  ) async {
    if (userIds.isEmpty) return {};

    final users = <String, UserModel>{};
    await Future.wait(
      userIds.map((id) async {
        try {
          final doc = await usersRef.doc(id).get();
          users[id] = doc.exists
              ? UserModel.fromDoc(doc)
              : placeholderUser(id);
        } catch (_) {
          users[id] = placeholderUser(id);
        }
      }),
    );
    return users;
  }

  /// Users the current user follows — used as the friends picker for group creation.
  static Future<List<UserModel>> getFollowingUsers(String currentUserId) async {
    try {
      final snapshot = await followingRef
          .doc(currentUserId)
          .collection('Following')
          .get();
      if (snapshot.docs.isEmpty) return [];

      final ids = snapshot.docs.map((doc) => doc.id).toSet();
      final usersMap = await fetchUsersByIds(ids);
      return ids.map((id) => usersMap[id]!).toList();
    } catch (e) {
      print('Error loading following users: $e');
      return [];
    }
  }

  static Future<Map<String, String>> fetchUniversityNamesByIds(
    Set<String> universityIds,
  ) async {
    if (universityIds.isEmpty) return {};

    final names = <String, String>{};
    await Future.wait(
      universityIds.map((id) async {
        try {
          final university = await getUniversityById(id);
          if (university != null) {
            names[id] = university.universityName;
          }
        } catch (_) {}
      }),
    );
    return names;
  }

  static Future<void> toggleSavePost(String postId, String currentUserId) async {
    final userDoc = await usersRef.doc(currentUserId).get();
    final savedIds = _parseSavedPostIds(
      userDoc.data() as Map<String, dynamic>?,
    );

    if (savedIds.contains(postId)) {
      await usersRef.doc(currentUserId).update({
        'savedPosts': FieldValue.arrayRemove([postId]),
      });
    } else {
      await usersRef.doc(currentUserId).set({
        'savedPosts': FieldValue.arrayUnion([postId]),
      }, SetOptions(merge: true));
    }
  }

  static Future<bool> isPostSaved(String postId, String currentUserId) async {
    final userDoc = await usersRef.doc(currentUserId).get();
    return _parseSavedPostIds(userDoc.data() as Map<String, dynamic>?)
        .contains(postId);
  }

  static Stream<List<FeedItem>> watchSavedFeedItems(String currentUserId) {
    return usersRef.doc(currentUserId).snapshots().asyncExpand((userDoc) {
      final savedIds = savedPostIdsFromUserDoc(userDoc);
      if (savedIds.isEmpty) {
        return Stream.value(<FeedItem>[]);
      }
      return Stream.fromFuture(fetchSavedPosts(savedIds));
    });
  }

  static Future<List<FeedItem>> fetchSavedPosts(List<String> postIds) async {
    final normalizedIds = _parseSavedPostIds({'savedPosts': postIds});
    if (normalizedIds.isEmpty) return [];

    final foundById = <String, FeedItem>{};
    const batchSize = 30;

    for (var i = 0; i < normalizedIds.length; i += batchSize) {
      final end = (i + batchSize < normalizedIds.length)
          ? i + batchSize
          : normalizedIds.length;
      final chunk = normalizedIds.sublist(i, end);
      if (chunk.isEmpty) continue;

      final socialSnapshot = await _firestore
          .collectionGroup('userPosts')
          .where('id', whereIn: chunk)
          .orderBy('timestamp', descending: true)
          .get();

      for (final doc in socialSnapshot.docs) {
        foundById[doc.id] = FeedItem.fromSocial(Post.fromDoc(doc));
      }
    }

    final missingIds = normalizedIds
        .where((id) => !foundById.containsKey(id))
        .toList();
    if (missingIds.isNotEmpty) {
      await Future.wait(
        missingIds.map((id) async {
          final item = await _fetchSavedUniversityPostById(id);
          if (item != null) {
            foundById[id] = item;
          }
        }),
      );
    }

    final items = <FeedItem>[];
    for (final id in normalizedIds.reversed) {
      final item = foundById[id];
      if (item != null) items.add(item);
    }
    return items;
  }

  static Future<FeedItem?> _fetchSavedUniversityPostById(String postId) async {
    final normalizedId = postId.trim();
    if (normalizedId.isEmpty) return null;

    try {
      final universitySnapshot = await _firestore
          .collectionGroup('userPostsUniversity')
          .where('id', isEqualTo: normalizedId)
          .limit(1)
          .get();

      if (universitySnapshot.docs.isNotEmpty) {
        return FeedItem.fromUniversity(
          PostUniversity.fromDoc(universitySnapshot.docs.first),
        );
      }
    } catch (e) {
      print('Error fetching saved university post $normalizedId: $e');
    }
    return null;
  }

  @Deprecated('Use fetchSavedPosts instead')
  static Future<List<FeedItem>> getFeedItemsForPostIds(
    List<String> postIds,
  ) => fetchSavedPosts(postIds);

  static Future<({Set<String> blockedUsers, Set<String> notInterestedAuthors})>
      getFeedVisibilityPreferences(String currentUserId) async {
    final doc = await usersRef.doc(currentUserId).get();
    final data = doc.data() as Map<String, dynamic>? ?? {};

    Set<String> parseStringSet(String key) {
      final raw = data[key];
      if (raw is! List) return <String>{};
      return raw.map((e) => e.toString()).toSet();
    }

    return (
      blockedUsers: parseStringSet('blockedUsers'),
      notInterestedAuthors: parseStringSet('notInterestedAuthors'),
    );
  }

  static Future<int> followersNum(String userId) async {
    QuerySnapshot followersSnapshot = await followersRef.doc(userId).collection(
        'Followers').get();
    return followersSnapshot.docs.length;
  }

  static Future<int> followingNum(String userId) async {
    QuerySnapshot followingSnapshot = await followingRef.doc(userId).collection(
        'Following').get();
    return followingSnapshot.docs.length;
  }

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> updateUserData(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).update({
        'name': user.name,
        'bio': user.bio,
        'university_n': user.university_n,
        'universityId': user.universityId,
        'profilePicture': user.profilePicture,
        'isPrivate': user.isPrivate,
        'notificationsEnabled': user.notificationsEnabled,
        'followRequests': user.followRequests,
      });
      print("تم تحديث البيانات بنجاح.");
    } catch (e) {
      print("خطأ في تحديث البيانات في Firestore: $e");
      throw e;
    }
  }

  static Future<void> updateUserPrivacy({
    required String userId,
    required bool isPrivate,
  }) async {
    await usersRef.doc(userId).update({'isPrivate': isPrivate});
  }

  static Future<void> updateNotificationsEnabled({
    required String userId,
    required bool notificationsEnabled,
  }) async {
    await usersRef.doc(userId).update({
      'notificationsEnabled': notificationsEnabled,
    });
  }

  static Future<bool> isUserPrivate(String userId) async {
    final doc = await usersRef.doc(userId).get();
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return data['isPrivate'] == true;
  }

  static Future<bool> hasPendingFollowRequest(
    String currentUserId,
    String visitedUserId,
  ) async {
    final doc = await usersRef.doc(visitedUserId).get();
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final requests = data['followRequests'];
    if (requests is! List) return false;
    return requests.contains(currentUserId);
  }

  static Future<List<String>> getFollowRequests(String userId) async {
    final doc = await usersRef.doc(userId).get();
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final requests = data['followRequests'];
    if (requests is! List) return [];
    return requests.map((e) => e.toString()).toList();
  }

  static Future<void> _addFollowRelationship(
    String currentUserId,
    String visitedUserId,
  ) async {
    await followingRef.doc(currentUserId).collection('Following').doc(
          visitedUserId,
        ).set({});
    await followersRef.doc(visitedUserId).collection('Followers').doc(
          currentUserId,
        ).set({});
  }

  static Future<FollowOutcome> followUser(
    String currentUserId,
    String visitedUserId,
  ) async {
    if (currentUserId == visitedUserId) {
      return FollowOutcome.alreadyFollowing;
    }

    if (await isFollowingUser(currentUserId, visitedUserId)) {
      return FollowOutcome.alreadyFollowing;
    }

    if (await hasPendingFollowRequest(currentUserId, visitedUserId)) {
      return FollowOutcome.alreadyRequested;
    }

    final isPrivate = await isUserPrivate(visitedUserId);
    if (isPrivate) {
      await usersRef.doc(visitedUserId).update({
        'followRequests': FieldValue.arrayUnion([currentUserId]),
      });
      return FollowOutcome.requested;
    }

    await _addFollowRelationship(currentUserId, visitedUserId);
    return FollowOutcome.followed;
  }

  static Future<void> unFollowUser(
    String currentUserId,
    String visitedUserId,
  ) async {
    final followingDoc = await followingRef
        .doc(currentUserId)
        .collection('Following')
        .doc(visitedUserId)
        .get();
    if (followingDoc.exists) {
      await followingDoc.reference.delete();
    }

    final followerDoc = await followersRef
        .doc(visitedUserId)
        .collection('Followers')
        .doc(currentUserId)
        .get();
    if (followerDoc.exists) {
      await followerDoc.reference.delete();
    }

    await usersRef.doc(visitedUserId).update({
      'followRequests': FieldValue.arrayRemove([currentUserId]),
    });
  }

  static Future<void> acceptFollowRequest(
    String ownerUserId,
    String requesterUserId,
  ) async {
    await usersRef.doc(ownerUserId).update({
      'followRequests': FieldValue.arrayRemove([requesterUserId]),
    });
    await _addFollowRelationship(requesterUserId, ownerUserId);
  }

  static Future<void> declineFollowRequest(
    String ownerUserId,
    String requesterUserId,
  ) async {
    await usersRef.doc(ownerUserId).update({
      'followRequests': FieldValue.arrayRemove([requesterUserId]),
    });
  }

  static Future<QuerySnapshot> searchUsers(String name) async {
    QuerySnapshot users = await usersRef.where(
        'name', isGreaterThanOrEqualTo: name).where(
        'name', isLessThan: name + 'z').get();
    return users;
  }


  static Future<bool> isFollowingUser(
    String currentUserId,
    String visitedUserId,
  ) async {
    DocumentSnapshot followingDoc = await followersRef
        .doc(visitedUserId)
        .collection('Followers')
        .doc(currentUserId)
        .get();
    return followingDoc.exists;
  }

  static void createPost(Post post, {String? category}) async {
    postRef.doc(post.authorId).set({'postTime': post.timestamp});

    final postData = <String, dynamic>{
      'authorId': post.authorId,
      'text': post.text,
      'image': post.image,
      'timestamp': post.timestamp,
      'likes': post.likes,
      'retweets': post.retweets,
      'viewsCount': 0,
      'commentsCount': 0,
    };
    if (category != null && category.isNotEmpty) {
      postData['category'] = category;
    }

    DocumentReference doc = await postRef.doc(post.authorId).collection(
        'userPosts').add(postData);

    await doc.update({'id': doc.id, 'postId': doc.id});

    QuerySnapshot followerSnapshot = await followersRef
        .doc(post.authorId)
        .collection('Followers')
        .get();

    for (var docSnapshot in followerSnapshot.docs) {
      feedRefs.doc(docSnapshot.id).collection('userFeed').doc(doc.id).set({
        'authorId': post.authorId,
        'text': post.text,
        'image': post.image,
        'timestamp': post.timestamp,
        'likes': post.likes,
        'retweets': post.retweets,
        'id': doc.id,
      });
    }
  }

  static Future<void> addBook(UploadPdf book) async {
    try {
      await booksRef.add(book.toMap());
    } catch (e) {
      print("Error adding book: $e");
      throw e;
    }
  }

  static Future<List<UploadPdf>> getBooksByUser(String userId) async {
    try {
      final snapshot = await booksRef
          .where('authorId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs.map((doc) => UploadPdf.fromDoc(doc)).toList();
    } catch (e) {
      print("Error getting user books: $e");
      return [];
    }
  }

  static Future<void> deleteBook(String bookId) async {
    try {
      await booksRef.doc(bookId).delete();
    } catch (e) {
      print("Error deleting book: $e");
      throw e;
    }
  }

  static Future<void> markAsSold(String bookId) async {
    try {
      await booksRef.doc(bookId).update({'isSold': true});
    } catch (e) {
      print("Error marking book as sold: $e");
      throw e;
    }
  }

  static Stream<List<UploadPdf>> getUserBooksStream(String userId) {
    return FirebaseFirestore.instance
        .collection('books')
        .where('authorId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs
            .map((doc) => UploadPdf.fromDoc(doc))
            .toList());
  }

  static Stream<List<UploadPdf>> getAllBooksStream() {
    return FirebaseFirestore.instance
        .collection('books')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs
            .map((doc) => UploadPdf.fromDoc(doc))
            .toList());
  }

  static Future<List<Post>> getUserPosts(String userId) async {
    QuerySnapshot userPostsSnap = await postRef.doc(userId).collection(
        'userPosts').orderBy('timestamp', descending: true).get();
    List<Post> userPosts = userPostsSnap.docs.map((doc) => Post.fromDoc(doc))
        .toList();
    return userPosts;
  }

  /// Social posts authored by [userId] under their university page.
  static Future<List<PostUniversity>> getUserUniversityPosts(
    String userId,
    String universityId,
  ) async {
    if (universityId.isEmpty) return [];

    try {
      final snapshot = await universityPostsRef
          .doc(universityId)
          .collection('userPostsUniversity')
          .where('authorId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs.map((doc) => PostUniversity.fromDoc(doc)).toList();
    } catch (e) {
      try {
        final snapshot = await universityPostsRef
            .doc(universityId)
            .collection('userPostsUniversity')
            .where('authorId', isEqualTo: userId)
            .get();

        final posts =
            snapshot.docs.map((doc) => PostUniversity.fromDoc(doc)).toList();
        posts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        return posts;
      } catch (e2) {
        print('Error fetching user university posts: $e2');
        return [];
      }
    }
  }

  // Pagination — following feed
  static Future<PaginatedResult<Post>> getHomePostsFollowingPaginated(
    String currentUserId, {
    DocumentSnapshot? startAfter,
    int limit = FirestoreConstants.pageSize,
  }) async {
    try {
      Query query = feedRefs
          .doc(currentUserId)
          .collection('userFeed')
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final posts = snapshot.docs.map((doc) => Post.fromDoc(doc)).toList();

      return PaginatedResult(
        items: posts,
        lastDocument: snapshot.docs.isEmpty ? null : snapshot.docs.last,
        hasMore: snapshot.docs.length == limit,
      );
    } catch (e) {
      print('Error retrieving following posts: $e');
      return PaginatedResult<Post>(items: [], hasMore: false);
    }
  }

  static Future<List<Post>> getHomePostsFollowing(String currentUserId) async {
    final result = await getHomePostsFollowingPaginated(currentUserId);
    return result.items;
  }

  static Future<PaginatedResult<Post>> getAllPostsPaginated({
    DocumentSnapshot? startAfter,
    int limit = FirestoreConstants.pageSize,
  }) async {
    try {
      Query query = _firestore
          .collectionGroup('userPosts')
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final posts = snapshot.docs.map((doc) => Post.fromDoc(doc)).toList();

      return PaginatedResult(
        items: posts,
        lastDocument: snapshot.docs.isEmpty ? null : snapshot.docs.last,
        hasMore: snapshot.docs.length == limit,
      );
    } catch (e) {
      print('Error retrieving posts (collectionGroup): $e');
      return PaginatedResult<Post>(items: [], hasMore: false);
    }
  }

  static Future<List<Post>> getAllPosts() async {
    final result = await getAllPostsPaginated(limit: FirestoreConstants.pageSize);
    return result.items;
  }

  static Future<void> addComment({
    required String postId,
    required String userId,
    required String text,
    String? parentId,
    FeedItemSource? postSource,
    String? socialAuthorId,
    String? universityId,
  }) async {
    final doc = await _firestore.collection('comments').add({
      'postId': postId,
      'userId': userId,
      'text': text,
      'timestamp': Timestamp.now(),
      'parentId': parentId,
      'likesCount': 0,
    });
    await doc.update({'id': doc.id});

    if (postSource != null) {
      await _incrementPostCommentsCount(
        postId: postId,
        source: postSource,
        socialAuthorId: socialAuthorId,
        universityId: universityId,
      );
    }

    // Keep announcement discussion counters in sync when commenting on news.
    final announcementDoc = await universityAnnouncementsRef.doc(postId).get();
    if (announcementDoc.exists) {
      await universityAnnouncementsRef.doc(postId).update({
        'commentsCount': FieldValue.increment(1),
      });
    }
  }

  static Future<void> _incrementPostCommentsCount({
    required String postId,
    required FeedItemSource source,
    String? socialAuthorId,
    String? universityId,
  }) async {
    if (source == FeedItemSource.social && socialAuthorId != null) {
      await postRef
          .doc(socialAuthorId)
          .collection('userPosts')
          .doc(postId)
          .update({'commentsCount': FieldValue.increment(1)});
      return;
    }

    if (source == FeedItemSource.university && universityId != null) {
      await universityPostsRef
          .doc(universityId)
          .collection('userPostsUniversity')
          .doc(postId)
          .update({'commentsCount': FieldValue.increment(1)});
    }
  }

  static CollectionReference<Map<String, dynamic>> get _commentsRef =>
      _firestore.collection('comments');

  /// Self-heals legacy comments missing [likesCount], then sorts by engagement.
  static Future<List<Comment>> getComments(
    String postId, {
    String? currentUserId,
  }) async {
    QuerySnapshot<Map<String, dynamic>> snapshot;

    try {
      snapshot = await _commentsRef
          .where('postId', isEqualTo: postId)
          .orderBy('likesCount', descending: true)
          .orderBy('timestamp', descending: true)
          .get();
    } catch (_) {
      snapshot = await _commentsRef
          .where('postId', isEqualTo: postId)
          .get();
    }

    await _healMissingLikesCount(snapshot.docs);

    final comments = await _mapCommentDocs(snapshot.docs);
    comments.sort(Comment.compareByEngagement);
    return comments;
  }

  static Future<void> _healMissingLikesCount(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final healFutures = <Future<void>>[];

    for (final doc in docs) {
      if (!doc.data().containsKey('likesCount')) {
        healFutures.add(doc.reference.update({'likesCount': 0}));
      }
    }

    if (healFutures.isNotEmpty) {
      await Future.wait(healFutures);
    }
  }

  static Future<List<Comment>> _mapCommentDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    if (docs.isEmpty) return [];

    final userIds = docs
        .map((doc) => doc.data()['userId'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    final userDocs = await Future.wait(
      userIds.map((id) => usersRef.doc(id).get()),
    );

    final usersById = <String, DocumentSnapshot>{
      for (final doc in userDocs)
        if (doc.exists) doc.id: doc,
    };

    return docs.map((doc) {
      final userId = doc.data()['userId'] as String? ?? '';
      final userDoc = usersById[userId];
      final username = userDoc?['name'] ?? 'User';
      final profilePicture = userDoc?['profilePicture'] ?? '';

      return Comment.fromSnapshot(
        doc,
        username: username,
        profilePicture: profilePicture,
      );
    }).toList();
  }

  static Future<bool> isCommentLiked(String currentUserId, String commentId) async {
    final doc = await commentLikesRef
        .doc(commentId)
        .collection('likes')
        .doc(currentUserId)
        .get();
    return doc.exists;
  }

  static Future<Set<String>> getLikedCommentIds(
    String currentUserId,
    List<String> commentIds,
  ) async {
    if (commentIds.isEmpty) return {};

    final liked = <String>{};
    await Future.wait(
      commentIds.map((id) async {
        if (await isCommentLiked(currentUserId, id)) {
          liked.add(id);
        }
      }),
    );
    return liked;
  }

  static Future<void> likeComment(String currentUserId, String commentId) async {
    final likeRef =
        commentLikesRef.doc(commentId).collection('likes').doc(currentUserId);
    final commentRef = _commentsRef.doc(commentId);

    final doc = await likeRef.get();
    if (!doc.exists) {
      await likeRef.set({});
      await commentRef.update({'likesCount': FieldValue.increment(1)});
    }
  }

  static Future<void> unlikeComment(String currentUserId, String commentId) async {
    final likeRef =
        commentLikesRef.doc(commentId).collection('likes').doc(currentUserId);
    final commentRef = _commentsRef.doc(commentId);

    final doc = await likeRef.get();
    if (doc.exists) {
      await likeRef.delete();
      await commentRef.update({'likesCount': FieldValue.increment(-1)});
    }
  }

  static Future<void> recordSocialPostView({
    required String authorId,
    required String postId,
  }) async {
    await postRef
        .doc(authorId)
        .collection('userPosts')
        .doc(postId)
        .update({'viewsCount': FieldValue.increment(1)});
  }

  static Future<void> recordUniversityPostView({
    required String universityId,
    required String postId,
  }) async {
    await universityPostsRef
        .doc(universityId)
        .collection('userPostsUniversity')
        .doc(postId)
        .update({'viewsCount': FieldValue.increment(1)});
  }

  static Future<PaginatedResult<UploadPdf>> getBooksPaginated({
    DocumentSnapshot? startAfter,
    int limit = FirestoreConstants.pageSize,
  }) async {
    try {
      Query query = booksRef
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final books = snapshot.docs.map((doc) => UploadPdf.fromDoc(doc)).toList();

      return PaginatedResult(
        items: books,
        lastDocument: snapshot.docs.isEmpty ? null : snapshot.docs.last,
        hasMore: snapshot.docs.length == limit,
      );
    } catch (e) {
      return PaginatedResult<UploadPdf>(items: [], hasMore: false);
    }
  }

  static Future<PaginatedResult<Comment>> getCommentsPaginated(
    String postId, {
    DocumentSnapshot? startAfter,
    int limit = FirestoreConstants.pageSize,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _commentsRef
          .where('postId', isEqualTo: postId)
          .orderBy('likesCount', descending: true)
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final comments = await _mapCommentDocs(snapshot.docs);
      comments.sort(Comment.compareByEngagement);

      return PaginatedResult(
        items: comments,
        lastDocument: snapshot.docs.isEmpty ? null : snapshot.docs.last,
        hasMore: snapshot.docs.length == limit,
      );
    } catch (_) {
      try {
        Query<Map<String, dynamic>> fallback = _commentsRef
            .where('postId', isEqualTo: postId)
            .orderBy('timestamp', descending: true)
            .limit(limit);

        if (startAfter != null) {
          fallback = fallback.startAfterDocument(startAfter);
        }

        final snapshot = await fallback.get();
        await _healMissingLikesCount(snapshot.docs);
        final comments = await _mapCommentDocs(snapshot.docs);
        comments.sort(Comment.compareByEngagement);

        return PaginatedResult(
          items: comments,
          lastDocument: snapshot.docs.isEmpty ? null : snapshot.docs.last,
          hasMore: snapshot.docs.length == limit,
        );
      } catch (e) {
        return PaginatedResult<Comment>(items: [], hasMore: false);
      }
    }
  }

  static Future<void> likePost(String currentUserId, Post post) async {
    try {
      final postDoc = postRef.doc(post.authorId).collection('userPosts').doc(post.id);
      final likeRef = likesRef.doc(post.id).collection('postLikes').doc(currentUserId);

      final doc = await likeRef.get();
      if (!doc.exists) {
        await likeRef.set({});
        await postDoc.update({'likes': FieldValue.increment(1)});
      }
    } catch (e) {
      print("Error liking post: $e");
      rethrow;
    }
  }

  static Future<void> unlikePost(String currentUserId, Post post) async {
    try {
      final postDoc = postRef.doc(post.authorId).collection('userPosts').doc(post.id);
      final likeRef = likesRef.doc(post.id).collection('postLikes').doc(currentUserId);

      final doc = await likeRef.get();
      if (doc.exists) {
        await likeRef.delete();
        await postDoc.update({'likes': FieldValue.increment(-1)});
      }
    } catch (e) {
      print("Error unliking post: $e");
      rethrow;
    }
  }

  static Future<bool> isLiked(String currentUserId, Post post) async {
    DocumentSnapshot userDoc = await likesRef.doc(post.id).collection(
        'postLikes').doc(currentUserId).get();
    return userDoc.exists;
  }

  // static Future<void> likeUniversityPost(String currentUserId, PostUniversity postUn) async {
  //   try {
  //     DocumentReference postDoc = FirebaseFirestore.instance
  //         .collection('universityPosts')
  //         .doc(postUn.universityId)
  //         .collection('userPostsUniversity')
  //         .doc(postUn.id);
  //
  //     await postDoc.update({'likes': FieldValue.increment(1)});
  //
  //     await likesUnRef
  //         .doc(postUn.id)
  //         .collection('likes')
  //         .doc(currentUserId)
  //         .set({});
  //   } catch (e) {
  //     print("Error liking post: $e");
  //   }
  // }
  //
  // static Future<void> unlikeUniversityPost(String currentUserId, PostUniversity postUn) async {
  //   try {
  //     DocumentReference postDoc = FirebaseFirestore.instance
  //         .collection('universityPosts')
  //         .doc(postUn.universityId)
  //         .collection('userPostsUniversity')
  //         .doc(postUn.id);
  //
  //     await postDoc.update({'likes': FieldValue.increment(-1)});
  //
  //     await likesUnRef
  //         .doc(postUn.id)
  //         .collection('likes')
  //         .doc(currentUserId)
  //         .delete();
  //   } catch (e) {
  //     print("Error unliking university post: $e");
  //   }
  // }

  static Future<void> likeUniversityPost(String currentUserId, PostUniversity postUn) async {
    try {
      final postDoc = universityPostsRef
          .doc(postUn.universityId)
          .collection('userPostsUniversity')
          .doc(postUn.id);

      final likeRef = likesUnRef
          .doc(postUn.id)
          .collection('likes')
          .doc(currentUserId);

      final doc = await likeRef.get();
      if (!doc.exists) {
        await likeRef.set({});
        await postDoc.update({'likes': FieldValue.increment(1)});
      }
    } catch (e) {
      print("Error liking post: $e");
      rethrow;
    }
  }

  static Future<void> unlikeUniversityPost(String currentUserId, PostUniversity postUn) async {
    try {
      final postDoc = universityPostsRef
          .doc(postUn.universityId)
          .collection('userPostsUniversity')
          .doc(postUn.id);

      final likeRef = likesUnRef
          .doc(postUn.id)
          .collection('likes')
          .doc(currentUserId);

      final doc = await likeRef.get();
      if (doc.exists) {
        await likeRef.delete();
        await postDoc.update({'likes': FieldValue.increment(-1)});
      }
    } catch (e) {
      print("Error unliking university post: $e");
      rethrow;
    }
  }

  static Future<bool> isUniversityPostLiked(String currentUserId, PostUniversity postUn) async {
    DocumentSnapshot userDoc = await likesUnRef
        .doc(postUn.id)
        .collection('likes')
        .doc(currentUserId)
        .get();
    return userDoc.exists;
  }

  static Future<List<UserModel>> getPostLikers({
    required FeedItemSource source,
    required String postId,
  }) async {
    final likesSnapshot = source == FeedItemSource.university
        ? await likesUnRef.doc(postId).collection('likes').get()
        : await likesRef.doc(postId).collection('postLikes').get();

    if (likesSnapshot.docs.isEmpty) return [];

    final likerIds = likesSnapshot.docs.map((doc) => doc.id).toList();
    final userDocs = await Future.wait(
      likerIds.map((id) => usersRef.doc(id).get()),
    );

    return userDocs
        .where((doc) => doc.exists)
        .map(UserModel.fromDoc)
        .toList();
  }

  static Future<void> createUniversity(University university) async {
    try {
      await FirebaseFirestore.instance
          .collection('universities')
          .doc(university.id)
          .set(university.toMap());
    } catch (e) {
      print("خطأ في إنشاء الجامعة: $e");
      throw Exception("حدث خطأ أثناء حفظ بيانات الجامعة.");
    }
  }

  static Future<List<University>> getUniversities() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('universities')
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs.map((doc) => University.fromDoc(doc)).toList();
    } catch (e) {
      print("خطأ في جلب الجامعات: $e");
      throw Exception("فشل في تحميل الجامعات");
    }
  }

  static Future<void> createPostUniversity(PostUniversity postUniversity) async {
    try {
      DocumentReference universityPostRef = FirebaseFirestore.instance
          .collection('universityPosts')
          .doc(postUniversity.universityId)
          .collection('userPostsUniversity')
          .doc();

      String newId = universityPostRef.id;

      await universityPostRef.set({
        'id': newId,
        'postId': newId,
        'authorId': postUniversity.authorId,
        'universityId': postUniversity.universityId,
        'text': postUniversity.text,
        'image': postUniversity.image,
        'timestamp': FieldValue.serverTimestamp(),
        'likes': 0,
        'retweets': 0,
        'viewsCount': 0,
        'commentsCount': 0,
      });

      print("✅ تم حفظ المنشور بنجاح في مسار الجامعة: $newId");
    } catch (e) {
      print("🚨 خطأ أثناء إنشاء المنشور: $e");
      rethrow;
    }
  }

  static Future<PaginatedResult<PostUniversity>> getPostUniversityPaginated(
    String universityId, {
    DocumentSnapshot? startAfter,
    int limit = FirestoreConstants.pageSize,
  }) async {
    try {
      Query query = universityPostsRef
          .doc(universityId)
          .collection('userPostsUniversity')
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final posts = snapshot.docs.map((doc) => PostUniversity.fromDoc(doc)).toList();

      return PaginatedResult(
        items: posts,
        lastDocument: snapshot.docs.isEmpty ? null : snapshot.docs.last,
        hasMore: snapshot.docs.length == limit,
      );
    } catch (e) {
      return PaginatedResult<PostUniversity>(items: [], hasMore: false);
    }
  }

  static Future<List<PostUniversity>> getAllPostUniversity() async {
    List<PostUniversity> allPosts = [];

    try {
      final userSnapshots = await universityPostsRef.get();

      for (var userDoc in userSnapshots.docs) {
        final postSnapshots = await universityPostsRef
            .doc(userDoc.id)
            .collection('userPostsUniversity')
            .orderBy('timestamp', descending: true)
            .get();

        for (var postDoc in postSnapshots.docs) {
          allPosts.add(PostUniversity.fromDoc(postDoc));
        }
      }

      return allPosts;
    } catch (e) {
      print('Error fetching university posts: $e');
      return [];
    }
  }

  static Future<List<PostUniversity>> getPostUniversity(String universityId) async {
    final result = await getPostUniversityPaginated(universityId);
    return result.items;
  }

  static Future<University?> getUniversityById(String universityId) async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('universities').doc(universityId).get();
      if (doc.exists) {
        return University.fromDoc(doc);
      } else {
        return null;
      }
    } catch (e) {
      print("خطأ أثناء جلب بيانات الجامعة: $e");
      return null;
    }
  }

  static Future<void> createFranklyUniversity(Frankly franklyUniversity) async {
    try {
      DocumentReference doc = await franklyUniversityRef
          .doc(franklyUniversity.authorId)
          .collection('userFranklyUniversity')
          .add({
        'authorId': franklyUniversity.authorId,
        'universityId': franklyUniversity.universityId,
        'text': franklyUniversity.text,
        'timestamp': franklyUniversity.timestamp,
        'likes': franklyUniversity.likes,
        'retweets': franklyUniversity.retweets,
      });
    } catch (e) {
      print("🚨 خطأ أثناء إنشاء المنشور: $e");
      rethrow;
    }
  }

  static Future<List<Frankly>> getFranklyUniversity(String universityId) async {
    List<Frankly> franklyUniversity = [];

    try {
      QuerySnapshot postSnapshots = await FirebaseFirestore.instance
          .collectionGroup('userFranklyUniversity')
          .where('universityId', isEqualTo: universityId)
          .get();
          // .collectionGroup('userFranklyUniversity')
          // .where('universityId', isEqualTo: universityId)
          // .orderBy('timestamp', descending: true)
          // .get();

      print('عدد الوثائق المسترجعة: ${postSnapshots.docs.length}');

      for (var franklyDoc in postSnapshots.docs) {
        franklyUniversity.add(Frankly.fromDoc(franklyDoc));
      }

      print('عدد المنشورات: ${franklyUniversity.length}');
      return franklyUniversity;
    } catch (e) {
      print('🚨 خطأ في جلب المنشورات: $e');
      return [];
    }
  }

  static Future<void> createMajorUniversity(Major majorUniversity) async {
    try {
      final exists = await majorNameExistsForUniversity(
        universityId: majorUniversity.universityId,
        majorName: majorUniversity.majorName,
      );
      if (exists) {
        throw MajorAlreadyExistsException(majorUniversity.majorName);
      }

      await majorUniversityRef
          .doc(majorUniversity.authorId)
          .collection('userMajorUniversity')
          .add({
        'authorId': majorUniversity.authorId,
        'universityId': majorUniversity.universityId,
        'majorName': majorUniversity.majorName.trim(),
        'majorDetails': majorUniversity.majorDetails.trim(),
        // Keep legacy `major` field for older clients / queries.
        'major': majorUniversity.majorName.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("🚨 خطأ أثناء إنشاء التخصص: $e");
      rethrow;
    }
  }

  /// Returns true if a major with the same name already exists for [universityId]
  /// (case-insensitive, trimmed). Checks both `majorName` and legacy `major`.
  static Future<bool> majorNameExistsForUniversity({
    required String universityId,
    required String majorName,
  }) async {
    final target = majorName.trim().toLowerCase();
    if (target.isEmpty || universityId.isEmpty) return false;

    final existing = await getMajorUniversity(universityId);
    return existing.any(
      (m) => m.majorName.trim().toLowerCase() == target,
    );
  }

  static Future<Map<String, String?>> getUserUniversity(String userId) async {
    try {
      final doc = await usersRef.doc(userId).get();
      if (!doc.exists) {
        return {'universityId': null, 'universityName': null};
      }
      final data = doc.data()!;
      return {
        'universityId': data['universityId'] as String?,
        'universityName': data['university_n'] as String?,
      };
    } catch (e) {
      print('Error loading user university: $e');
      return {'universityId': null, 'universityName': null};
    }
  }

  static Future<void> setUserUniversity(
    String userId, {
    required String universityId,
    required String universityName,
  }) async {
    await usersRef.doc(userId).update({
      'universityId': universityId,
      'university_n': universityName,
    });
  }

  static Future<void> subscribeUniversity(
    String userId,
    String universityId,
  ) async {
    await subscribeUniversityRef
        .doc(userId)
        .collection('subscribe')
        .doc(universityId)
        .set({
      'universityId': universityId,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await usersRef.doc(userId).update({
      'followedUniversities': FieldValue.arrayUnion([universityId]),
    });
  }

  static Future<void> unsubscribeUniversity(
    String userId,
    String universityId,
  ) async {
    await subscribeUniversityRef
        .doc(userId)
        .collection('subscribe')
        .doc(universityId)
        .delete();

    await usersRef.doc(userId).update({
      'followedUniversities': FieldValue.arrayRemove([universityId]),
    });
  }

  static Future<Set<String>> getFollowedUniversityIds(String userId) async {
    try {
      final snapshot = await subscribeUniversityRef
          .doc(userId)
          .collection('subscribe')
          .get();

      return snapshot.docs.map((doc) => doc.id).toSet();
    } catch (e) {
      print('Error loading followed universities: $e');
      return {};
    }
  }

  static Future<bool> isSubscribedToUniversity(
    String userId,
    String universityId,
  ) async {
    final doc = await subscribeUniversityRef
        .doc(userId)
        .collection('subscribe')
        .doc(universityId)
        .get();
    return doc.exists;
  }

  static Stream<List<PostUniversity>> watchUniversityPosts(
    String universityId,
  ) {
    return universityPostsRef
        .doc(universityId)
        .collection('userPostsUniversity')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => PostUniversity.fromDoc(doc)).toList(),
        );
  }

  static Future<List<Major>> getMajorUniversity(String universityId) async {
    List<Major> majorUniversity = [];

    try {
      QuerySnapshot postSnapshots = await FirebaseFirestore.instance
          .collectionGroup('userMajorUniversity')
          .where('universityId', isEqualTo: universityId)
          .get();

      print('عدد الوثائق المسترجعة: ${postSnapshots.docs.length}');

      for (var doc in postSnapshots.docs) {
        majorUniversity.add(Major.fromDoc(doc));
      }

      print('عدد المنشورات: ${majorUniversity.length}');
      return majorUniversity;
    } catch (e) {
      print('🚨 خطأ في جلب المنشورات: $e');
      return [];
    }
  }

  /// Saves metadata for a campus file after Cloudinary upload.
  static Future<String> createUniversityFile({
    required String fileName,
    required String major,
    required String fileUrl,
    required String universityId,
    required String uploadedBy,
    required String fileType,
  }) async {
    final trimmedName = fileName.trim();
    final trimmedMajor = major.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('fileName cannot be empty');
    }
    if (trimmedMajor.isEmpty) {
      throw ArgumentError('major cannot be empty');
    }
    if (fileUrl.trim().isEmpty) {
      throw ArgumentError('fileUrl cannot be empty');
    }

    final doc = await universityFilesRef.add({
      'fileName': trimmedName,
      'major': trimmedMajor,
      'majorLower': trimmedMajor.toLowerCase(),
      'fileUrl': fileUrl.trim(),
      'universityId': universityId,
      'uploadedBy': uploadedBy,
      'fileType': fileType,
      'uploadedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Live files for a university, optionally filtered by major (flexible match).
  static Stream<List<UniversityFile>> watchUniversityFiles({
    required String universityId,
    String? majorQuery,
  }) {
    if (universityId.isEmpty) return Stream.value(const []);

    return universityFilesRef
        .where('universityId', isEqualTo: universityId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      var files = snapshot.docs.map(UniversityFile.fromDoc).toList();

      final query = majorQuery?.trim().toLowerCase() ?? '';
      if (query.isEmpty) return files;

      return files.where((file) {
        final major = file.majorLower;
        return major == query ||
            major.startsWith(query) ||
            major.contains(query);
      }).toList();
    });
  }

  static Future<String> createProfessorReview({
    required String professorName,
    required String courseName,
    required String courseMajor,
    required String reviewDetails,
    required int stars,
    required String universityId,
    required String authorId,
  }) async {
    final trimmedProfessor = professorName.trim();
    final trimmedCourse = courseName.trim();
    final trimmedMajor = courseMajor.trim();
    final trimmedDetails = reviewDetails.trim();

    if (trimmedProfessor.isEmpty) {
      throw ArgumentError('professorName cannot be empty');
    }
    if (trimmedCourse.isEmpty) {
      throw ArgumentError('courseName cannot be empty');
    }
    if (trimmedMajor.isEmpty) {
      throw ArgumentError('courseMajor cannot be empty');
    }
    if (trimmedDetails.isEmpty) {
      throw ArgumentError('reviewDetails cannot be empty');
    }
    if (stars < 1 || stars > 5) {
      throw ArgumentError('stars must be between 1 and 5');
    }

    final doc = await professorReviewsRef.add({
      'professorName': trimmedProfessor,
      'professorNameLower': trimmedProfessor.toLowerCase(),
      'courseName': trimmedCourse,
      'courseMajor': trimmedMajor,
      'reviewDetails': trimmedDetails,
      'stars': stars,
      'universityId': universityId,
      'authorId': authorId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Live professor reviews for a university (newest first).
  static Stream<List<ProfessorReview>> watchProfessorReviews(
    String universityId,
  ) {
    if (universityId.isEmpty) return Stream.value(const []);

    return professorReviewsRef
        .where('universityId', isEqualTo: universityId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(ProfessorReview.fromDoc).toList(),
        );
  }

  /// Aggregated Google-Maps-style professor summaries for [universityId].
  static Stream<List<ProfessorRatingSummary>> watchProfessorRatingSummaries(
    String universityId,
  ) {
    return watchProfessorReviews(universityId).map(
      ProfessorRatingSummary.fromReviews,
    );
  }

  static Future<String> createUniversityAnnouncement({
    required String title,
    required String category,
    required String content,
    required String universityId,
    required String authorId,
    String attachmentUrl = '',
  }) async {
    final trimmedTitle = title.trim();
    final trimmedCategory = category.trim();
    final trimmedContent = content.trim();

    if (trimmedTitle.isEmpty) {
      throw ArgumentError('title cannot be empty');
    }
    if (trimmedCategory.isEmpty) {
      throw ArgumentError('category cannot be empty');
    }
    if (trimmedContent.isEmpty) {
      throw ArgumentError('content cannot be empty');
    }

    final doc = await universityAnnouncementsRef.add({
      'title': trimmedTitle,
      'category': trimmedCategory,
      'content': trimmedContent,
      'attachmentUrl': attachmentUrl.trim(),
      'universityId': universityId,
      'authorId': authorId,
      'likesCount': 0,
      'dislikesCount': 0,
      'commentsCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  static Stream<List<UniversityAnnouncement>> watchUniversityAnnouncements(
    String universityId,
  ) {
    if (universityId.isEmpty) return Stream.value(const []);

    return universityAnnouncementsRef
        .where('universityId', isEqualTo: universityId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(UniversityAnnouncement.fromDoc).toList(),
        );
  }

  static Future<AnnouncementReaction> getAnnouncementReaction({
    required String announcementId,
    required String userId,
  }) async {
    final doc = await announcementReactionsRef
        .doc(announcementId)
        .collection('reactions')
        .doc(userId)
        .get();
    if (!doc.exists) return AnnouncementReaction.none;
    final type = doc.data()?['type']?.toString();
    if (type == 'like') return AnnouncementReaction.like;
    if (type == 'dislike') return AnnouncementReaction.dislike;
    return AnnouncementReaction.none;
  }

  /// Sets like/dislike (or clears by passing [AnnouncementReaction.none]).
  static Future<void> setAnnouncementReaction({
    required String announcementId,
    required String userId,
    required AnnouncementReaction reaction,
  }) async {
    final announcementRef = universityAnnouncementsRef.doc(announcementId);
    final reactionRef = announcementReactionsRef
        .doc(announcementId)
        .collection('reactions')
        .doc(userId);

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final announcementSnap = await tx.get(announcementRef);
      if (!announcementSnap.exists) {
        throw StateError('Announcement not found');
      }

      final reactionSnap = await tx.get(reactionRef);
      final previous = reactionSnap.exists
          ? (reactionSnap.data()?['type']?.toString() ?? '')
          : '';

      int likes = (announcementSnap.data()?['likesCount'] as int?) ?? 0;
      int dislikes = (announcementSnap.data()?['dislikesCount'] as int?) ?? 0;

      if (previous == 'like') likes = (likes - 1).clamp(0, 1 << 30);
      if (previous == 'dislike') dislikes = (dislikes - 1).clamp(0, 1 << 30);

      if (reaction == AnnouncementReaction.none) {
        if (reactionSnap.exists) tx.delete(reactionRef);
      } else {
        final next = reaction == AnnouncementReaction.like ? 'like' : 'dislike';
        if (next == 'like') likes += 1;
        if (next == 'dislike') dislikes += 1;
        tx.set(reactionRef, {
          'type': next,
          'userId': userId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      tx.update(announcementRef, {
        'likesCount': likes,
        'dislikesCount': dislikes,
      });
    });
  }

  static Future<void> incrementAnnouncementCommentsCount(
    String announcementId,
  ) async {
    await universityAnnouncementsRef.doc(announcementId).update({
      'commentsCount': FieldValue.increment(1),
    });
  }


// last version add button subscribe
  // static Future<int> subscribeNumUniversity(String userId) async {
  //   QuerySnapshot subscribeSnapshot = await subscribeNumUniversity(userId).doc(userId).collection(
  //       'subscribe').get();
  //   return subscribeSnapshot.docs.length;
  // }
  //
  // static Future<void> followUser(String currentUserId,
  //     String visitedUserId) async {
  //   subscribeNumUniversity.doc(currentUserId).collection('subscribe')
  //       .doc(visitedUserId)
  //       .set({
  //   });
  //   followersRef.doc(visitedUserId).collection('Followers')
  //       .doc(currentUserId)
  //       .set({
  //   });
  // }
  //
  // static Future<void> unSubscribe(String currentUserId,
  //     String visitedUserId) async {
  //   subscribeNumUniversity.doc(currentUserId).collection('Following')
  //       .doc(visitedUserId)
  //       .get()
  //       .then((doc) {
  //     if (doc.exists) {
  //       doc.reference.delete();
  //     }
  //   });
  //   followersRef.doc(visitedUserId).collection('Followers')
  //       .doc(currentUserId)
  //       .get()
  //       .then((doc) {
  //     if (doc.exists) {
  //       doc.reference.delete();
  //     }
  //   });
  // }
  //
  // static Future<bool> isSubscribeUser(String currentUserId,
  //     String visitedUserId) async {
  //   DocumentSnapshot followingDoc = await followersRef.doc(visitedUserId)
  //       .collection('Followers').doc(currentUserId)
  //       .get();
  //   return followingDoc.exists;
  // }
  //
  // static Future<List> getHomePostsSubscribe(String currentUserId) async {
  //   try {
  //     QuerySnapshot homePostsFollowing = await feedRefs.doc(currentUserId)
  //         .collection('userFeed').orderBy('timestamp', descending: true)
  //         .get();
  //     List<Post> followingPosts = homePostsFollowing.docs.map((doc) =>
  //         Post.fromDoc(doc)).toList();
  //     return followingPosts;
  //   } catch (e) {
  //     print('Error retrieving posts: $e');
  //     return [];
  //   }
  // }
}