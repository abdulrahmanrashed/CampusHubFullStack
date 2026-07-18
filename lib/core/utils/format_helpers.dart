/// Converts a number into a compact human-readable string.
///
/// - < 1 000 → exact number (e.g. 999)
/// - >= 1 000 and < 1 000 000 → rounded to 1 decimal when needed (e.g. 1K, 1.5K)
/// - >= 1 000 000 → (e.g. 1M, 1.2M)
String formatCompactCount(int count) {
  if (count < 1000) return count.toString();

  if (count < 1000000) {
    final value = count / 1000;
    return '${_formatValue(value)}K';
  }

  final value = count / 1000000;
  return '${_formatValue(value)}M';
}

String _formatValue(double value) {
  final rounded = (value * 10).round() / 10;
  return rounded == rounded.truncateToDouble()
      ? rounded.truncate().toString()
      : rounded.toString();
}