import 'dart:async';

import 'package:campushub/HomePage/Post/PostContainer.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/Post.dart';
import 'package:campushub/service/model/PostUniversity.dart';
import 'package:campushub/service/model/feed_item.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class _SavedPostRow {
  final FeedItem item;
  final UserModel author;
  final String? universityName;

  const _SavedPostRow({
    required this.item,
    required this.author,
    this.universityName,
  });
}

class SavedPostsPage extends StatefulWidget {
  final String currentUserId;

  const SavedPostsPage({super.key, required this.currentUserId});

  @override
  State<SavedPostsPage> createState() => _SavedPostsPageState();
}

class _SavedPostsPageState extends State<SavedPostsPage> {
  static const _whereInLimit = 30;

  List<String> _normalizeSavedPostIds(List<String> ids) {
    final seen = <String>{};
    final normalized = <String>[];
    for (final raw in ids) {
      final id = raw.trim();
      if (id.isEmpty || seen.contains(id)) continue;
      seen.add(id);
      normalized.add(id);
    }
    return normalized;
  }

  List<FeedItem> _sortBySavedOrder(
    List<String> savedIds,
    Map<String, FeedItem> foundById,
  ) {
    final items = <FeedItem>[];
    for (final id in savedIds.reversed) {
      final item = foundById[id];
      if (item != null) items.add(item);
    }
    return items;
  }

  Stream<List<FeedItem>> _socialSavedPostsStream(List<String> savedPostIds) {
    if (savedPostIds.isEmpty) {
      return Stream.value(const <FeedItem>[]);
    }

    if (savedPostIds.length <= _whereInLimit) {
      return FirebaseFirestore.instance
          .collectionGroup('userPosts')
          .where('id', whereIn: savedPostIds)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => FeedItem.fromSocial(Post.fromDoc(doc)))
                .toList(),
          );
    }

    final controller = StreamController<List<FeedItem>>.broadcast();
    final chunkResults = <int, List<FeedItem>>{};
    final subscriptions = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];

    void emitMerged() {
      final merged = <String, FeedItem>{};
      for (final chunk in chunkResults.values) {
        for (final item in chunk) {
          merged[item.id] = item;
        }
      }
      controller.add(_sortBySavedOrder(savedPostIds, merged));
    }

    for (var i = 0; i < savedPostIds.length; i += _whereInLimit) {
      final chunkIndex = i ~/ _whereInLimit;
      final end = (i + _whereInLimit < savedPostIds.length)
          ? i + _whereInLimit
          : savedPostIds.length;
      final chunk = savedPostIds.sublist(i, end);

      final subscription = FirebaseFirestore.instance
          .collectionGroup('userPosts')
          .where('id', whereIn: chunk)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .listen(
        (snapshot) {
          chunkResults[chunkIndex] = snapshot.docs
              .map((doc) => FeedItem.fromSocial(Post.fromDoc(doc)))
              .toList();
          emitMerged();
        },
        onError: controller.addError,
      );
      subscriptions.add(subscription);
    }

    controller.onCancel = () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    };

    return controller.stream;
  }

  Future<List<FeedItem>> _fetchUniversitySavedPosts(List<String> ids) async {
    if (ids.isEmpty) return const <FeedItem>[];

    final items = <FeedItem>[];
    await Future.wait(
      ids.map((id) async {
        try {
          final snapshot = await FirebaseFirestore.instance
              .collectionGroup('userPostsUniversity')
              .where('id', isEqualTo: id)
              .limit(1)
              .get();
          if (snapshot.docs.isNotEmpty) {
            items.add(
              FeedItem.fromUniversity(
                PostUniversity.fromDoc(snapshot.docs.first),
              ),
            );
          }
        } catch (_) {}
      }),
    );
    return items;
  }

  Future<List<_SavedPostRow>> _buildSavedPostRows(List<FeedItem> items) async {
    if (items.isEmpty) return const <_SavedPostRow>[];

    final authorIds = items.map((item) => item.authorId).toSet();
    final universityIds = items
        .where((item) => item.universityId != null)
        .map((item) => item.universityId!)
        .toSet();

    final authors = await DatabaseService.fetchUsersByIds(authorIds);
    final universityNames = await DatabaseService.fetchUniversityNamesByIds(
      universityIds,
    );

    return items
        .map(
          (item) => _SavedPostRow(
            item: item,
            author: authors[item.authorId] ??
                DatabaseService.placeholderUser(item.authorId),
            universityName: item.universityId != null
                ? universityNames[item.universityId]
                : null,
          ),
        )
        .toList();
  }

  Stream<List<_SavedPostRow>> _watchSavedPostRows(List<String> savedPostIds) {
    final normalizedIds = _normalizeSavedPostIds(savedPostIds);
    if (normalizedIds.isEmpty) {
      return Stream.value(const <_SavedPostRow>[]);
    }

    return _socialSavedPostsStream(normalizedIds).asyncMap((socialItems) async {
      final foundById = {for (final item in socialItems) item.id: item};
      final missingUniversityIds = normalizedIds
          .where((id) => !foundById.containsKey(id))
          .toList();

      if (missingUniversityIds.isNotEmpty) {
        final universityItems = await _fetchUniversitySavedPosts(
          missingUniversityIds,
        );
        for (final item in universityItems) {
          foundById.putIfAbsent(item.id, () => item);
        }
      }

      final items = _sortBySavedOrder(normalizedIds, foundById);
      return _buildSavedPostRows(items);
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bookmark_border_rounded,
              size: 56,
              color: AppColors.textMuted.withValues(alpha: 0.6),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'لا توجد منشورات محفوظة بعد',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostsList(
    List<_SavedPostRow> rows,
    Set<String> savedPostIds,
  ) {
    if (rows.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        return PostContainer(
          key: ValueKey(row.item.id),
          item: row.item,
          author: row.author,
          currentUserId: widget.currentUserId,
          universityName: row.universityName,
          savedPostIds: savedPostIds,
          useStaticMediaPlaceholder: true,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('المنشورات المحفوظة'),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: usersRef.doc(widget.currentUserId).snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting &&
              !userSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (userSnapshot.hasError) {
            return const Center(
              child: Text('حدث خطأ أثناء تحميل المنشورات المحفوظة'),
            );
          }

          final savedPostIds = userSnapshot.hasData
              ? DatabaseService.savedPostIdsFromUserDoc(userSnapshot.data!)
              : const <String>[];

          if (savedPostIds.isEmpty) {
            return _buildEmptyState();
          }

          return StreamBuilder<List<_SavedPostRow>>(
            key: ValueKey(savedPostIds.join(',')),
            stream: _watchSavedPostRows(savedPostIds),
            builder: (context, postsSnapshot) {
              if (postsSnapshot.connectionState == ConnectionState.waiting &&
                  !postsSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              if (postsSnapshot.hasError) {
                return const Center(
                  child: Text('حدث خطأ أثناء تحميل المنشورات المحفوظة'),
                );
              }

              return _buildPostsList(
                postsSnapshot.data ?? const <_SavedPostRow>[],
                savedPostIds.toSet(),
              );
            },
          );
        },
      ),
    );
  }
}
