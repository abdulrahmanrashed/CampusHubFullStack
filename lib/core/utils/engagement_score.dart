/// Popularity scoring for feed ranking.
abstract final class EngagementScore {
  static const double likesWeight = 1;
  static const double commentsWeight = 2;
  static const double viewsWeight = 0.5;

  static double calculate({
    required int likesCount,
    required int commentsCount,
    required int viewsCount,
  }) {
    return (likesCount * likesWeight) +
        (commentsCount * commentsWeight) +
        (viewsCount * viewsWeight);
  }
}
