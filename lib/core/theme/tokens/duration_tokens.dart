/// Animation duration tokens.
///
/// When [MediaQuery.disableAnimations] is `true`, use [instant] instead.
abstract final class AppDuration {
  static const Duration instant = Duration.zero;
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration page = Duration(milliseconds: 300);
}
