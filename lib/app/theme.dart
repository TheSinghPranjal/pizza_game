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

/// Colours that change between day and night. Food, outlines and buttons keep their [Palette] colours:
/// at night the room goes dark and the cooking stays lit.
class Skin {
  const Skin._({required this.text, required this.inkSoft, required this.tomato, required this.basil, required this.neededBowl, this.emptyStar, this.scenery, this.wood, this.paper});

  final Color text;
  final Color inkSoft;
  final Color tomato;
  final Color basil;

  /// Strength of the light patch behind bowls the order needs.
  final double neededBowl;

  /// Dims unearned stars, which would otherwise glow like earned ones.
  final Color? emptyStar;

  /// Laid over background pictures.
  final Color? scenery;

  /// Recolour the panel pictures; null leaves them as painted.
  final ColorFilter? wood;
  final ColorFilter? paper;

  static const day = Skin._(text: Palette.ink, inkSoft: Palette.inkSoft, tomato: Palette.tomato, basil: Palette.basil, neededBowl: .45);
  static const night = Skin._(
    text: Color(0xFFFBEBD0),
    inkSoft: Color(0xFFD6BFA6),
    tomato: Color(0xFFFF9179),
    basil: Color(0xFFA3D08B),
    neededBowl: .75,
    emptyStar: Color(0xFF6F6277),
    scenery: Color(0xFF5A6196),
    wood: ColorFilter.mode(Color(0xFF85707C), BlendMode.modulate),
    // Turns lightness around: cream paper becomes deep plum and its pencil border a warm tan.
    paper: ColorFilter.matrix([
      -.186, -.366, -.071, 0, 203, //
      -.154, -.303, -.059, 0, 169, //
      -.096, -.189, -.037, 0, 136, //
      0, 0, 0, 1, 0,
    ]),
  );
}

extension SkinContext on BuildContext {
  Skin get skin => Theme.of(this).brightness == Brightness.dark ? Skin.night : Skin.day;
}

/// Text on the 1920 × 1080 reference stage. With no colour it takes the one its panel sets.
abstract final class Type {
  static TextStyle title(double size, {Color? color}) =>
      TextStyle(fontFamily: 'Chewy', fontSize: size, color: color, height: 1.05, letterSpacing: .5);
  static TextStyle body(double size, {Color? color, bool bold = false}) =>
      TextStyle(fontFamily: 'Mali', fontSize: size, color: color, height: 1.15, fontWeight: bold ? FontWeight.w700 : FontWeight.w600);

  /// Light lettering with a pencil outline, for use on artwork.
  static List<Shadow> outline([Color c = Palette.ink, double w = 3]) => [
    for (final o in const [Offset(1, 0), Offset(-1, 0), Offset(0, 1), Offset(0, -1), Offset(.7, .7), Offset(-.7, .7), Offset(.7, -.7), Offset(-.7, -.7)])
      Shadow(color: c, offset: o * w),
  ];
}

final gameTheme = _theme(Brightness.light, Palette.paper, Palette.cream);
final gameDarkTheme = _theme(Brightness.dark, const Color(0xFF2B2438), const Color(0xFF342C3A));

ThemeData _theme(Brightness brightness, Color page, Color surface) => ThemeData(
  fontFamily: 'Mali',
  scaffoldBackgroundColor: page,
  colorScheme: ColorScheme.fromSeed(seedColor: Palette.tomato, brightness: brightness, surface: surface),
  splashFactory: NoSplash.splashFactory,
  highlightColor: Colors.transparent,
);
