import 'package:flutter/painting.dart';

/// Reads a `#RRGGBB` or `#AARRGGBB` color. Returns [fallback] if [hex] is not
/// a correct color.
Color colorFromHex(String hex, {Color fallback = const Color(0xFF4F46E5)}) {
  final digits = hex.startsWith('#') ? hex.substring(1) : hex;
  final value = int.tryParse(digits, radix: 16);
  if (value == null) return fallback;
  return switch (digits.length) {
    6 => Color(0xFF000000 | value),
    8 => Color(value),
    _ => fallback,
  };
}
