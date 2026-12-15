import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/constants/tuning.dart';
import '../../orders/domain/order.dart';
import '../domain/pizza.dart';
import 'sprites.dart';

abstract final class FoodColors {
  static const sauce = {'tomato_sauce': Color(0xFFD4513C), 'pesto': Color(0xFF86AA52), 'white_sauce': Color(0xFFF8EFD9), 'bbq': Color(0xFF85432D)};
  static const cheese = {'mozzarella': Color(0xFFFDF3D8), 'cheddar': Color(0xFFF3B24C), 'parmesan': Color(0xFFF3DD98), 'blue_cheese': Color(0xFFF1EDDA)};

  static const _crust = [
    (0.0, Color(0xFFF7E4BC)),
    (.6, Color(0xFFF1CF92)),
    (1.0, Color(0xFFEDBE72)),
    (1.6, Color(0xFFCB8743)),
    (2.2, Color(0xFF94592F)),
    (2.8, Color(0xFF4A352B)),
  ];

  static Color crust(double bake) {
    for (var i = 1; i < _crust.length; i++) {
      final (a, ca) = _crust[i - 1];
      final (b, cb) = _crust[i];
      if (bake <= b) return Color.lerp(ca, cb, (bake - a) / (b - a))!;
    }
    return _crust.last.$2;
  }
}

Path wobblyCircle(Offset c, double r, int seed, {double amp = .012, int n = 22, double sx = 1, double sy = 1}) {
  final rnd = math.Random(seed);
  final pts = [
    for (var i = 0; i < n; i++)
      () {
        final a = i / n * 2 * math.pi, k = r * (1 + (rnd.nextDouble() - .5) * 2 * amp);
        return c + Offset(math.cos(a) * k * sx, math.sin(a) * k * sy);
      }(),
  ];
  final p = Path()..moveTo((pts.last.dx + pts.first.dx) / 2, (pts.last.dy + pts.first.dy) / 2);
  for (var i = 0; i < n; i++) {
    final a = pts[i], b = pts[(i + 1) % n];
    p.quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
  }
  return p..close();
}

/// Draws a whole pizza around the origin with a board radius of [board].
class PizzaArt {
  PizzaArt(this.sprites, this.asset);

  final SpriteStore sprites;

  /// Ingredient ID to its (prepared, cooked) pictures.
  final (String?, String?) Function(String id) asset;

  static const _pieceSize = {
    'pepperoni': .40,
    'tomato': .42,
    'ham': .34,
    'bacon': .42,
    'shrimp': .38,
    'olive': .27,
    'corn': .32,
    'sausage': .34,
    'basil': .32,
    'jalapeno': .30,
    'pineapple': .32,
  };

  static double rim(CrustType c) => switch (c) {
    CrustType.thin => .075,
    CrustType.regular => .115,
    CrustType.thick => .165,
  };

  void paint(Canvas canvas, Pizza p, double board, double bake) {
    final r = board * p.size.scale, seed = p.id.hashCode, inner = r * (1 - rim(p.crust)), crust = FoodColors.crust(bake);
    final rnd = math.Random(seed);

    canvas.drawPath(wobblyCircle(Offset(r * .02, r * .045), r * 1.01, seed), Paint()..color = const Color(0x40502E1E));
    final edge = wobblyCircle(Offset.zero, r, seed);
    canvas.drawPath(edge, Paint()..color = crust);
    canvas.save();
    canvas.clipPath(edge);
    canvas.drawPath(
      wobblyCircle(Offset(-r * .03, -r * .035), r, seed),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .07
        ..color = Color.lerp(crust, const Color(0xFF6B2F1A), .35)!.withValues(alpha: .45),
    );
    if (bake > .5) {
      final spot = Paint()..color = Color.lerp(crust, const Color(0xFF5A2F18), .5)!.withValues(alpha: ((bake - .5) * .7).clamp(0, .75));
      for (var i = 0; i < 26; i++) {
        final a = rnd.nextDouble() * 2 * math.pi, d = r * (1 - rim(p.crust) * (.15 + rnd.nextDouble() * .7)), s = r * (.012 + rnd.nextDouble() * .028);
        canvas.drawOval(Rect.fromCenter(center: Offset(math.cos(a) * d, math.sin(a) * d), width: s * 2.4, height: s * 1.7), spot);
      }
    }
    canvas.restore();
    final well = wobblyCircle(Offset.zero, inner, seed + 1);
    canvas.drawPath(well, Paint()..color = Color.lerp(FoodColors.crust(bake * .72), Colors.white, .22)!);
    canvas.drawPath(
      well,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .012
        ..color = Palette.ink.withValues(alpha: .28),
    );

    if (p.sauceId != null) _sauce(canvas, p, r, inner, well, bake);
    canvas.save();
    canvas.clipPath(wobblyCircle(Offset.zero, r * (1 - rim(p.crust) * .6), seed + 1));
    for (final q in p.placements) {
      if (FoodColors.cheese[q.ingredientId] case final c?) _melt(canvas, Offset(q.x, q.y) * r, r, q.id, c, bake);
    }
    canvas.restore();
    for (final q in p.placements) {
      final at = Offset(q.x, q.y) * r, cheese = FoodColors.cheese[q.ingredientId];
      cheese != null ? _cheese(canvas, at, r, q.id, cheese, bake) : _piece(canvas, at, r, q, bake);
    }
    if (bake > 2) {
      canvas.drawPath(edge, Paint()..color = const Color(0xFF2A1C16).withValues(alpha: ((bake - 2) * .7).clamp(0, .6)));
    }
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..color = Palette.ink;
    canvas.drawPath(edge, ink..strokeWidth = math.max(1.6, r * .017));
    canvas.drawPath(
      wobblyCircle(Offset(r * .006, -r * .006), r, seed + 5),
      ink
        ..strokeWidth = math.max(.8, r * .006)
        ..color = Palette.ink.withValues(alpha: .5),
    );
  }

  void _sauce(Canvas canvas, Pizza p, double r, double inner, Path well, double bake) {
    final base = FoodColors.sauce[p.sauceId] ?? Palette.tomato, cell = 2 / Tuning.sauceGrid * r;
    final path = Path(), rim = Path();
    for (final i in p.sauceCells) {
      final (x, y) = Pizza.cellCentre(i);
      final c = Offset(x, y) * r, k = 1.02 + (i * 37 % 10) * .022;
      path.addOval(Rect.fromCircle(center: c, radius: cell * k));
      rim.addOval(Rect.fromCircle(center: c, radius: cell * k + r * .016));
    }
    if (p.sauceCoverage > .9) {
      path.addPath(wobblyCircle(Offset.zero, inner * .955, 77, amp: .018), Offset.zero);
      rim.addPath(wobblyCircle(Offset.zero, inner * .955 + r * .016, 77, amp: .018), Offset.zero);
    }
    final colour = Color.lerp(base, base.computeLuminance() > .6 ? const Color(0xFFDDA75A) : const Color(0xFF6A2A18), (bake * .12).clamp(0, .3))!;
    canvas.save();
    canvas.clipPath(well);
    canvas.drawPath(rim, Paint()..color = Color.lerp(colour, Palette.ink, .38)!);
    canvas.drawPath(path, Paint()..color = colour);
    final shine = Paint()..color = Colors.white.withValues(alpha: .14), dark = Paint()..color = Palette.ink.withValues(alpha: .06);
    for (final i in p.sauceCells) {
      if (i % 5 != 0 && i % 7 != 0) continue;
      final (x, y) = Pizza.cellCentre(i);
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y) * r, width: cell * 1.5, height: cell * .5), i % 5 == 0 ? shine : dark);
    }
    canvas.restore();
  }

  static double _meltAt(double bake) => ((bake - .25) / .75).clamp(0.0, 1.0);

  /// The melted pool under the strands; kept inside the crust.
  void _melt(Canvas canvas, Offset at, double r, int seed, Color colour, double bake) {
    final melt = _meltAt(bake), rnd = math.Random(seed * 131);
    if (melt > 0) {
      final blob = wobblyCircle(at, r * (.20 + .10 * melt), seed, amp: .2, n: 9);
      canvas.drawPath(
        blob,
        Paint()
          ..color = Color.lerp(colour, const Color(0xFF9A6A30), .42)!.withValues(alpha: melt * .9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .018,
      );
      canvas.drawPath(blob, Paint()..color = Color.lerp(colour, const Color(0xFFF2C566), melt * .4)!.withValues(alpha: melt * .95));
      if (bake > .9) {
        final toast = Paint()..color = const Color(0xFFC07A35).withValues(alpha: ((bake - .9) * .55).clamp(0, .6));
        for (var i = 0; i < 3; i++) {
          canvas.drawOval(Rect.fromCenter(center: at + Offset(rnd.nextDouble() - .5, rnd.nextDouble() - .5) * r * .34, width: r * .07, height: r * .05), toast);
        }
      }
    }
  }

  void _cheese(Canvas canvas, Offset at, double r, int seed, Color colour, double bake) {
    final melt = _meltAt(bake), rnd = math.Random(seed * 131);
    final fade = 1 - melt * .92;
    if (fade < .1) return;
    final under = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .036
      ..color = Color.lerp(colour, Palette.ink, .42)!.withValues(alpha: fade);
    final over = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .023
      ..color = colour.withValues(alpha: fade);
    for (var i = 0; i < 11; i++) {
      final a = rnd.nextDouble() * 2 * math.pi,
          d = math.sqrt(rnd.nextDouble()) * r * .2,
          t = rnd.nextDouble() * math.pi,
          l = r * (.035 + rnd.nextDouble() * .03);
      final c = at + Offset(math.cos(a), math.sin(a)) * d, v = Offset(math.cos(t), math.sin(t)) * l, bend = Offset(-v.dy, v.dx) * (rnd.nextDouble() - .5);
      final path = Path()
        ..moveTo(c.dx - v.dx, c.dy - v.dy)
        ..quadraticBezierTo(c.dx + bend.dx, c.dy + bend.dy, c.dx + v.dx, c.dy + v.dy);
      canvas
        ..drawPath(path, under)
        ..drawPath(path, over);
    }
  }

  void _piece(Canvas canvas, Offset at, double r, Placement q, double bake) {
    final (raw, cooked) = asset(q.ingredientId);
    final a = sprites[raw], b = sprites[cooked], s = r * (_pieceSize[q.ingredientId] ?? .36);
    final dst = Rect.fromCenter(center: Offset.zero, width: s, height: s), t = ((bake - .4) / .8).clamp(0.0, 1.0);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(q.rotation);
    for (final (img, alpha) in [(a, t < 1 ? 1.0 : 0.0), (b, t)]) {
      if (img == null || alpha == 0) continue;
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, alpha),
      );
    }
    canvas.restore();
  }

  /// Direction of cut [i], spread evenly and starting upright.
  static double cutAngle(int i, int slices) => math.pi / 2 + i * 2 * math.pi / slices;
}

/// Caches the drawn pizza and redraws only when it, or its bake colour, changes.
class PizzaView extends StatefulWidget {
  const PizzaView({super.key, required this.pizza, required this.art, required this.bake, this.clock, this.showGuides = false});

  final Pizza pizza;
  final PizzaArt art;
  final double Function() bake;
  final Listenable? clock;
  final bool showGuides;

  @override
  State<PizzaView> createState() => _PizzaViewState();
}

class _PizzaViewState extends State<PizzaView> with SingleTickerProviderStateMixin {
  late final AnimationController _split;

  @override
  void initState() {
    super.initState();
    _split = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: widget.pizza.isFullyCut ? 1 : 0);
  }

  ui.Picture? _picture;
  (Object, Object, Object, Object, Object)? _key;

  ui.Picture picture(double board) {
    final bucket = (widget.bake() * 40).round(),
        key = (widget.pizza.id, widget.pizza.placements.length * 100003 + widget.pizza.revision, bucket, widget.art.sprites.version, board);
    if (key == _key) return _picture!;
    _picture?.dispose();
    final rec = ui.PictureRecorder();
    widget.art.paint(Canvas(rec), widget.pizza, board, bucket / 40);
    _key = key;
    return _picture = rec.endRecording();
  }

  @override
  void didUpdateWidget(PizzaView old) {
    super.didUpdateWidget(old);
    if (widget.pizza.id != old.pizza.id) {
      _split.value = widget.pizza.isFullyCut ? 1 : 0;
    } else if (widget.pizza.isFullyCut && _split.value == 0) {
      _split.forward();
    }
  }

  @override
  void dispose() {
    _split.dispose();
    _picture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size.infinite, painter: _PizzaPainter(this, widget.pizza.revision, Listenable.merge([widget.clock, _split, widget.art.sprites]))),
  );
}

class _PizzaPainter extends CustomPainter {
  _PizzaPainter(this.s, this.revision, Listenable repaint) : super(repaint: repaint);
  final _PizzaViewState s;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    final p = s.widget.pizza, board = size.shortestSide / 2 * .97, pic = s.picture(board), r = board * p.size.scale;
    canvas.translate(size.width / 2, size.height / 2);
    if (p.isFullyCut && p.plannedSlices > 0) {
      final n = p.plannedSlices, step = 2 * math.pi / n, off = r * .045 * Curves.easeOutBack.transform(s._split.value);
      for (var i = 0; i < n; i++) {
        final a = PizzaArt.cutAngle(i, n), mid = a + step / 2;
        final wedge = Path()
          ..moveTo(0, 0)
          ..lineTo(math.cos(a) * r * 1.6, math.sin(a) * r * 1.6)
          ..lineTo(math.cos(mid) * r * 1.9, math.sin(mid) * r * 1.9)
          ..lineTo(math.cos(a + step) * r * 1.6, math.sin(a + step) * r * 1.6)
          ..close();
        canvas
          ..save()
          ..translate(math.cos(mid) * off, math.sin(mid) * off)
          ..clipPath(wedge)
          ..drawPicture(pic)
          ..restore();
      }
      return;
    }
    canvas.drawPicture(pic);
    if (p.plannedSlices == 0) return;
    for (var i = 0; i < p.plannedSlices ~/ 2; i++) {
      final a = PizzaArt.cutAngle(i, p.plannedSlices), v = Offset(math.cos(a), math.sin(a)) * r;
      if (i < p.cuts) {
        canvas
          ..drawLine(
            -v,
            v,
            Paint()
              ..color = Palette.ink
              ..strokeWidth = r * .03
              ..strokeCap = StrokeCap.round,
          )
          ..drawLine(
            -v,
            v,
            Paint()
              ..color = const Color(0xFFF3D9A8)
              ..strokeWidth = r * .012,
          );
      } else if (s.widget.showGuides) {
        final dash = Paint()
          ..color = Colors.white.withValues(alpha: i == p.cuts ? .95 : .4)
          ..strokeWidth = r * .018
          ..strokeCap = StrokeCap.round;
        for (var t = -1.0; t < 1; t += .16) {
          canvas.drawLine(v * t, v * (t + .08), dash);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PizzaPainter old) => old.revision != revision || old.s.widget.pizza != s.widget.pizza;
}
