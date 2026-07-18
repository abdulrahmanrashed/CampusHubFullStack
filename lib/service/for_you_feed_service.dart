import 'dart:math';

import 'package:campushub/core/constants/firestore_constants.dart';
import 'package:campushub/service/model/Post.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Cursor state for the dual-source For You feed.
class ForYouFeedCursor {
  final DocumentSnapshot? socialDoc;
  final DocumentSnapshot? universityDoc;

  const ForYouFeedCursor({this.socialDoc, this.universityDoc});
}

class ForYouFeedResult {
  final List<FeedItem> items;
  final ForYouFeedCursor cursor;
  final bool hasMore;

  const ForYouFeedResult({
    required this.items,
    required this.cursor,
    required this.hasMore,
  });

  static const empty = ForYouFeedResult(
    items: [],
    cursor: ForYouFeedCursor(),
    hasMore: false,
  );
}

class _CandidateBatch<T> {
  final List<T> items;
  final DocumentSnapshot? lastDoc;
  final bool hasMore;

  const _CandidateBatch({
    required this.items,
    this.lastDoc,
    required this.hasMore,
  });
}

/// Builds the For You feed ranked by engagement score.
abstract final class ForYouFeedService {
  static final _firestore = FirebaseFirestore.instance;
  static final _random = Random();

  static const _candidateMultiplier = 3;

  static Future<ForYouFeedResult> fetchPage({
    ForYouFeedCursor? cursor,
    int limit = FirestoreConstants.pageSize,
    Set<String> blockedAuthorIds = const {},
    Set<String> notInterestedAuthorIds = const {},
  }) async {
    try {
      final fetchSize = limit * _candidateMultiplier;

      final results = await Future.wait([
        _fetchSocialCandidates(cursor?.socialDoc, fetchSize),
        _fetchUniversityCandidates(cursor?.universityDoc, fetchSize),
      ]);

      final socialBatch = results[0] as _CandidateBatch<Post>;
      final universityBatch = results[1] as _CandidateBatch<PostUniversity>;

      final candidates = <FeedItem>[
        ...socialBatch.items.map(FeedItem.fromSocial),
        ...universityBatch.items.map(FeedItem.fromUniversity),
      ];

      final visibleCandidates = _applyAuthorPreferenceFilters(
        candidates,
        blockedAuthorIds: blockedAuthorIds,
        notInterestedAuthorIds: notInterestedAuthorIds,
      );
      final items = _rankByDynamicScore(visibleCandidates, limit);

      return ForYouFeedResult(
        items: items,
        cursor: ForYouFeedCursor(
          socialDoc: socialBatch.lastDoc ?? cursor?.socialDoc,
          universityDoc: universityBatch.lastDoc ?? cursor?.universityDoc,
        ),
        hasMore: socialBatch.hasMore || universityBatch.hasMore,
      );
    } catch (e) {
      print('Error building For You feed: $e');
      return ForYouFeedResult.empty;
    }
  }

  static Future<_CandidateBatch<Post>> _fetchSocialCandidates(
    DocumentSnapshot? startAfter,
    int limit,
  ) async {
    Query query = _firestore
        .collectionGroup('userPosts')
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    return _CandidateBatch(
      items: snapshot.docs.map((doc) => Post.fromDoc(doc)).toList(),
      lastDoc: snapshot.docs.isEmpty ? null : snapshot.docs.last,
      hasMore: snapshot.docs.length == limit,
    );
  }

  static Future<_CandidateBatch<PostUniversity>> _fetchUniversityCandidates(
    DocumentSnapshot? startAfter,
    int limit,
  ) async {
    Query query = _firestore
        .collectionGroup('userPostsUniversity')
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    return _CandidateBatch(
      items: snapshot.docs.map((doc) => PostUniversity.fromDoc(doc)).toList(),
      lastDoc: snapshot.docs.isEmpty ? null : snapshot.docs.last,
      hasMore: snapshot.docs.length == limit,
    );
  }

  /// Dynamic "alive" feed ranking inspired by freshness + popularity.
  ///
  /// Base:
  ///   (likes + comments + (views * 0.1)) / ((ageHours + 2) ^ 1.2)
  ///
  /// Then:
  /// - New posts (< 6h) get a temporary boost.
  /// - Small random salt is added for diversity between refreshes.
  static List<FeedItem> _rankByDynamicScore(
    List<FeedItem> candidates,
    int limit,
  ) {
    if (candidates.isEmpty) return [];
    final now = DateTime.now();

    final scored = candidates.map((item) {
      final ageHours = now.difference(item.timestamp.toDate()).inMinutes / 60.0;
      final baseEngagement =
          item.likes + item.commentsCount + (item.viewsCount * 0.1);
      final decay = pow(ageHours + 2, 1.2).toDouble();
      var score = baseEngagement / decay;

      // New-post boost to keep feed fresh while app is early-stage.
      if (ageHours < 6) {
        score += 2.5;
      }

      // Small random jitter to avoid repetitive identical ordering.
      score += _random.nextDouble() * 0.35;

      return (item: item, score: score);
    }).toList()
      ..sort((a, b) {
        final scoreCompare = b.score.compareTo(a.score);
        if (scoreCompare != 0) return scoreCompare;
        return b.item.timestamp.compareTo(a.item.timestamp);
      });

    return scored.take(limit).map((entry) => entry.item).toList();
  }

  static List<FeedItem> _applyAuthorPreferenceFilters(
    List<FeedItem> items, {
    required Set<String> blockedAuthorIds,
    required Set<String> notInterestedAuthorIds,
  }) {
    return items.where((item) {
      if (blockedAuthorIds.contains(item.authorId)) return false;

      // Strongly suppress "not interested" authors while still allowing
      // occasional candidates for model exploration.
      if (notInterestedAuthorIds.contains(item.authorId)) {
        return _random.nextDouble() < 0.1;
      }

      return true;
    }).toList();
  }
}
