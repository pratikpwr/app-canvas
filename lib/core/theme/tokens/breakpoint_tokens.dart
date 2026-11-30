/// Responsive breakpoints.
///
/// Use [AppBreakpoints.pageMaxWidth] to cap content width on large screens.
abstract final class AppBreakpoints {
  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;

  /// Maximum content width for readable line lengths on wide screens.
  static const double pageMaxWidth = 800;

  /// Minimum horizontal gutter per breakpoint (responsive page gutter).
  static double gutterFor(double screenWidth) {
    if (screenWidth >= desktop) return 48;
    if (screenWidth >= tablet) return 32;
    return 16;
  }
}
