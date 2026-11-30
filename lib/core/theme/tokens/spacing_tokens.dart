/// Spacing scale used throughout the design system.
///
/// Based on a 4-pt grid. Reference via [AppSpacing.mdGutter] etc.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;

  /// Default horizontal page gutter.
  static const double pageGutter = lg;

  /// Min interactive element size (WCAG 2.5.5 AAA target).
  static const double minTapTarget = 48;
}
