import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Thin seam for the few places that need platform-specific behavior.
///
/// Import `platform_adaptive.dart` at the leaf-widget level rather than
/// importing `dart:io` or `foundation.dart` directly in feature code.
abstract final class PlatformAdaptive {
  static bool get isIOS => !kIsWeb && Platform.isIOS;
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;
  static bool get isWeb => kIsWeb;

  /// Cupertino-style bouncing scroll physics on iOS, clamping on Android/web.
  static ScrollPhysics get scrollPhysics => isIOS
      ? const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        )
      : const ClampingScrollPhysics();

  /// Platform-appropriate page route transition.
  static Route<T> pageRoute<T>({required Widget child}) {
    if (isIOS) {
      return PageRouteBuilder<T>(
        pageBuilder: (context, animation, secondaryAnimation) => child,
        transitionsBuilder: (context, animation, secondaryAnimation, childWidget) {
          const begin = Offset(1, 0);
          const end = Offset.zero;
          final tween = Tween(begin: begin, end: end)
              .chain(CurveTween(curve: Curves.easeInOut));
          return SlideTransition(
            position: animation.drive(tween),
            child: childWidget,
          );
        },
      );
    }
    return MaterialPageRoute<T>(builder: (_) => child);
  }
}
