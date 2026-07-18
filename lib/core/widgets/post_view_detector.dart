import 'package:campushub/service/post_view_tracker.dart';
import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Fires a one-time view per app session when the post is mostly on screen.
class PostViewDetector extends StatefulWidget {
  final PostViewTarget target;
  final Widget child;
  final ValueChanged<bool>? onViewRecorded;

  const PostViewDetector({
    super.key,
    required this.target,
    required this.child,
    this.onViewRecorded,
  });

  @override
  State<PostViewDetector> createState() => _PostViewDetectorState();
}

class _PostViewDetectorState extends State<PostViewDetector> {
  bool _hasTriggered = false;

  Future<void> _handleVisibility(double visibleFraction) async {
    if (_hasTriggered || visibleFraction < 0.6) return;

    _hasTriggered = true;
    final recorded =
        await PostViewTracker.instance.recordViewIfNeeded(widget.target);
    widget.onViewRecorded?.call(recorded);
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key('post_view_${widget.target.sessionKey}'),
      onVisibilityChanged: (info) => _handleVisibility(info.visibleFraction),
      child: widget.child,
    );
  }
}
