import 'package:flutter/material.dart';

abstract final class Palette {
  static const ink = Color(0xFF4B352A);
  static const inkSoft = Color(0xFF8A6A52);
  static const cream = Color(0xFFFFF4DC);
  static const paper = Color(0xFFFBE9C6);
  static const tomato = Color(0xFFD9543F);
  static const coral = Color(0xFFEE8B73);
  static const basil = Color(0xFF5E8F4B);
  static const cheese = Color(0xFFF3C253);
  static const sky = Color(0xFF8FBFD8);
  static const wood = Color(0xFFD9A566);
}

/// Text on the 1920 × 1080 reference stage.
abstract final class Type {
  static TextStyle title(double size, {Color color = Palette.ink}) =>
      TextStyle(fontFamily: 'Chewy', fontSize: size, color: color, height: 1.05, letterSpacing: .5);
  static TextStyle body(double size, {Color color = Palette.ink, bool bold = false}) =>
      TextStyle(fontFamily: 'Mali', fontSize: size, color: color, height: 1.15, fontWeight: bold ? FontWeight.w700 : FontWeight.w600);

  /// Light lettering with a pencil outline, for use on artwork.
  static List<Shadow> outline([Color c = Palette.ink, double w = 3]) => [
    for (final o in const [Offset(1, 0), Offset(-1, 0), Offset(0, 1), Offset(0, -1), Offset(.7, .7), Offset(-.7, .7), Offset(.7, -.7), Offset(-.7, -.7)])
      Shadow(color: c, offset: o * w),
  ];
}

final gameTheme = ThemeData(
  fontFamily: 'Mali',
  scaffoldBackgroundColor: Palette.paper,
  colorScheme: ColorScheme.fromSeed(seedColor: Palette.tomato, surface: Palette.cream),
  splashFactory: NoSplash.splashFactory,
  highlightColor: Colors.transparent,
);
