import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/profile/profile.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/auth_service.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Friend extends StatefulWidget {
  final String currentUserId;
  const Friend({super.key, required this.currentUserId});

  @override
  State<Friend> createState() => _FriendState();
}

class _FriendState extends State<Friend> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          title: const Text(
            'Community Circle',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
          centerTitle: true,
          bottom: const TabBar(
            indicatorColor: AppColors.primary,
            indicatorWeight: 2,
            indicatorSize: TabBarIndicatorSize.label,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textMuted,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            tabs: [
              Tab(text: 'Followers'),
              Tab(text: 'Following'),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildFollowRequestsSection(),
            Expanded(
              child: TabBarView(
                children: [
                  _UserListTab(
                    currentUserId: widget.currentUserId,
                    ref: followersRef,
                    collectionName: 'Followers',
                    isFollowersPage: true,
                  ),
                  _UserListTab(
                    currentUserId: widget.currentUserId,
                    ref: followingRef,
                    collectionName: 'Following',
                    isFollowersPage: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFollowRequestsSection() {
    return StreamBuilder<DocumentSnapshot>(
      stream: usersRef.doc(widget.currentUserId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final user = UserModel.fromDoc(snapshot.data!);
        if (!user.isPrivate || user.followRequests.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.person_add_alt_1_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Text(
                    'طلبات المتابعة',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: user.followRequests.length,
                separatorBuilder: (_, __) => const Divider(
                  height: 1,
                  color: AppColors.border,
                ),
                itemBuilder: (context, index) {
                  final requesterId = user.followRequests[index];
                  return _FollowRequestTile(
                    requesterId: requesterId,
                    ownerUserId: widget.currentUserId,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UserListTab extends StatelessWidget {
  final String currentUserId;
  final CollectionReference ref;
  final String collectionName;
  final bool isFollowersPage;

  const _UserListTab({
    required this.currentUserId,
    required this.ref,
    required this.collectionName,
    required this.isFollowersPage,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: ref.doc(currentUserId).collection(collectionName).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(isFollowersPage);
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final userId = snapshot.data!.docs[index].id;
            return FutureBuilder<DocumentSnapshot>(
              future: usersRef.doc(userId).get(),
              builder: (context, userSnapshot) {
                if (!userSnapshot.hasData) return const SizedBox.shrink();
                final user = UserModel.fromDoc(userSnapshot.data!);
                return _UserCard(
                  user: user,
                  currentUserId: currentUserId,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(bool isFollowersPage) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isFollowersPage ? Icons.group_outlined : Icons.person_add_outlined,
            size: 80,
            color: AppColors.textMuted.withValues(alpha: 0.4),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            isFollowersPage
                ? 'No followers yet'
                : "You aren't following anyone",
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _FollowRequestTile extends StatelessWidget {
  final String requesterId;
  final String ownerUserId;

  const _FollowRequestTile({
    required this.requesterId,
    required this.ownerUserId,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: usersRef.doc(requesterId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final user = UserModel.fromDoc(snapshot.data!);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.surfaceVariant,
                backgroundImage: user.profilePicture.isEmpty
                    ? const AssetImage('image/profileim.png') as ImageProvider
                    : CachedNetworkImageProvider(user.profilePicture),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (user.university_n.isNotEmpty)
                      Text(
                        user.university_n,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () async {
                  await DatabaseService.declineFollowRequest(
                    ownerUserId,
                    requesterId,
                  );
                },
                child: const Text(
                  'حذف',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              FilledButton(
                onPressed: () async {
                  await DatabaseService.acceptFollowRequest(
                    ownerUserId,
                    requesterId,
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('قبول'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UserCard extends StatefulWidget {
  final UserModel user;
  final String currentUserId;

  const _UserCard({
    required this.user,
    required this.currentUserId,
  });

  @override
  State<_UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<_UserCard> {
  bool _isFollowing = false;
  bool _isRequested = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFollowState();
  }

  Future<void> _loadFollowState() async {
    final following = await DatabaseService.isFollowingUser(
      widget.currentUserId,
      widget.user.id,
    );
    final requested = await DatabaseService.hasPendingFollowRequest(
      widget.currentUserId,
      widget.user.id,
    );
    if (mounted) {
      setState(() {
        _isFollowing = following;
        _isRequested = requested && !following;
        _loading = false;
      });
    }
  }

  Future<void> _toggleFollow() async {
    if (_isRequested) return;

    if (_isFollowing) {
      await DatabaseService.unFollowUser(widget.currentUserId, widget.user.id);
      if (mounted) {
        setState(() {
          _isFollowing = false;
          _isRequested = false;
        });
      }
      return;
    }

    final outcome = await DatabaseService.followUser(
      widget.currentUserId,
      widget.user.id,
    );

    if (!mounted) return;

    setState(() {
      if (outcome == FollowOutcome.followed) {
        _isFollowing = true;
        _isRequested = false;
      } else if (outcome == FollowOutcome.requested ||
          outcome == FollowOutcome.alreadyRequested) {
        _isRequested = true;
      }
    });
  }

  String get _buttonLabel {
    if (_isFollowing) return 'Unfollow';
    if (_isRequested) return 'تم إرسال الطلب';
    return 'Follow';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        leading: CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.surfaceVariant,
          backgroundImage: widget.user.profilePicture.isEmpty
              ? const AssetImage('image/profileim.png') as ImageProvider
              : CachedNetworkImageProvider(widget.user.profilePicture),
        ),
        title: Text(
          widget.user.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          widget.user.university_n,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 13,
          ),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Profile(
              currentUserId: widget.currentUserId,
              visitedUserId: widget.user.id,
            ),
          ),
        ),
        trailing: _loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : ElevatedButton(
                onPressed: _isRequested ? null : _toggleFollow,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isFollowing || _isRequested
                      ? AppColors.surfaceVariant
                      : AppColors.primary,
                  foregroundColor: _isFollowing || _isRequested
                      ? AppColors.textPrimary
                      : Colors.white,
                  disabledBackgroundColor: AppColors.surfaceVariant,
                  disabledForegroundColor: AppColors.textSecondary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  _buttonLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
      ),
    );
  }
}
