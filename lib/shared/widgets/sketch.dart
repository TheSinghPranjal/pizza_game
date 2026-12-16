import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import 'nine_patch.dart';

class GameIcon extends StatelessWidget {
  const GameIcon(this.name, {super.key, this.size = 48});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/icons/$name.webp',
    width: size,
    height: size,
    color: name == 'star_empty' ? context.skin.emptyStar : null,
    colorBlendMode: BlendMode.modulate,
    excludeFromSemantics: true,
  );
}

class RawIcon extends StatelessWidget {
  const RawIcon(this.ingredient, {super.key, this.size = 48});
  final String ingredient;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/images/ingredients/raw/$ingredient.webp', width: size, height: size, cacheWidth: 256, excludeFromSemantics: true);
}

/// A topping as it looks on a pizza; cheese and sauce fall back to their raw picture.
class PieceIcon extends StatelessWidget {
  const PieceIcon(this.asset, {super.key, this.size = 48});
  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(asset, width: size, height: size, excludeFromSemantics: true);
}

enum PanelKind {
  paper('panel_paper', Rect.fromLTRB(60, 60, 240, 240)),
  cream('panel_cream', Rect.fromLTRB(60, 60, 240, 240)),
  wood('panel_wood', Rect.fromLTRB(70, 70, 530, 330)),
  ticket('ticket', Rect.fromLTRB(50, 50, 250, 300)),
  bubble('bubble', Rect.fromLTRB(80, 160, 240, 200));

  const PanelKind(this.file, this.slice);
  final String file;
  final Rect slice;
}

class SketchPanel extends StatelessWidget {
  const SketchPanel({super.key, this.kind = PanelKind.paper, this.padding = const EdgeInsets.all(28), this.scale = 1.5, this.opacity = 1, this.child});

  final PanelKind kind;
  final EdgeInsets padding;

  /// Larger values give thinner borders.
  final double scale;
  final double opacity;
  final Widget? child;

  @override
  Widget build(BuildContext context) => NinePatch(
    asset: 'assets/images/ui/${kind.file}.webp',
    slice: kind.slice,
    scale: scale,
    opacity: opacity,
    filter: kind == PanelKind.wood ? context.skin.wood : context.skin.paper,
    child: DefaultTextStyle.merge(
      style: TextStyle(color: context.skin.text),
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Squashes its child while pressed, and clicks.
class Pressable extends ConsumerStatefulWidget {
  const Pressable({super.key, required this.onTap, required this.child, this.label, this.quiet = false});
  final VoidCallback? onTap;
  final Widget child;
  final String? label;

  /// Skip the click when the action makes its own sound.
  final bool quiet;

  @override
  ConsumerState<Pressable> createState() => _PressableState();
}

class _PressableState extends ConsumerState<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: widget.onTap != null,
    label: widget.label,
    // One clear name for screen readers instead of every word on the control.
    onTap: widget.onTap,
    excludeSemantics: widget.label != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (!widget.quiet) ref.read(feedbackProvider).tap();
              widget.onTap!();
            },
      child: AnimatedScale(scale: _down ? .92 : 1, duration: const Duration(milliseconds: 90), child: widget.child),
    ),
  );
}

class SketchButton extends StatelessWidget {
  const SketchButton({
    super.key,
    required this.text,
    required this.onTap,
    this.icon,
    this.color = 'red',
    this.height = 104,
    this.fontSize = 42,
    this.width,
    this.quiet = false,
  });

  final String text;
  final VoidCallback? onTap;
  final String? icon;
  final String color;
  final double height;
  final double fontSize;
  final double? width;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final c = onTap == null ? 'grey' : color, light = c == 'red' || c == 'green';
    return Pressable(
      onTap: onTap,
      label: text,
      quiet: quiet,
      child: SizedBox(
        height: height,
        width: width,
        child: NinePatch(
          asset: 'assets/images/ui/btn_$c.webp',
          slice: const Rect.fromLTRB(64, 56, 236, 64),
          scale: 130 / height,
          child: Padding(
            padding: EdgeInsets.fromLTRB(height * .34, 0, height * .34, height * .1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[GameIcon(icon!, size: height * .52), SizedBox(width: height * .12)],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      maxLines: 1,
                      style: Type.title(fontSize, color: light ? Palette.cream : Palette.ink).copyWith(shadows: light ? Type.outline(Palette.ink, 2.2) : null),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.onTap, required this.label, this.color = 'cream', this.size = 104, this.quiet = false});
  final String icon;
  final String label;
  final VoidCallback? onTap;
  final String color;
  final double size;
  final bool quiet;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    quiet: quiet,
    child: Opacity(
      opacity: onTap == null ? .55 : 1,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: const Alignment(0, -.1),
          children: [
            Image.asset('assets/images/ui/round_$color.webp', width: size, height: size, fit: BoxFit.fill, excludeFromSemantics: true),
            GameIcon(icon, size: size * .54),
          ],
        ),
      ),
    ),
  );
}

/// Coins, stars and similar: an icon and a number on a paper tag.
class IconTag extends StatelessWidget {
  const IconTag({super.key, required this.icon, required this.text, this.height = 76});
  final String icon;
  final String text;
  final double height;

  @override
  Widget build(BuildContext context) => SketchPanel(
    kind: PanelKind.paper,
    scale: 3.2,
    padding: EdgeInsets.fromLTRB(height * .2, height * .08, height * .32, height * .08),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameIcon(icon, size: height * .74),
        SizedBox(width: height * .12),
        Text(text, style: Type.title(height * .5)),
      ],
    ),
  );
}

/// A hand-drawn progress bar.
class SketchBar extends StatelessWidget {
  const SketchBar({super.key, required this.value, this.color = Palette.basil, this.height = 24});
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(double.infinity, height), painter: _BarPainter(value.clamp(0, 1), color));
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.value, this.color);
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2), box = RRect.fromRectAndRadius(Offset.zero & size, r);
    canvas.drawRRect(box, Paint()..color = Palette.cream);
    canvas.save();
    canvas.clipRRect(box);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width * value, size.height), Paint()..color = color);
    canvas.drawRect(Rect.fromLTWH(0, size.height * .16, size.width * value, size.height * .2), Paint()..color = const Color(0x55FFFFFF));
    canvas.restore();
    canvas.drawRRect(
      box,
      Paint()
        ..color = Palette.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.value != value || old.color != color;
}

class StarRow extends StatelessWidget {
  const StarRow(this.stars, {super.key, this.size = 48});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$stars of 3 stars',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [for (var i = 0; i < 3; i++) GameIcon(i < stars ? 'star' : 'star_empty', size: size)],
    ),
  );
}

/// Loops a one-row sprite sheet of eight frames.
class SpriteLoop extends StatefulWidget {
  const SpriteLoop(this.sheet, {super.key, required this.size, this.fps = 10});
  final String sheet;
  final double size;
  final int fps;

  @override
  State<SpriteLoop> createState() => _SpriteLoopState();
}

class _SpriteLoopState extends State<SpriteLoop> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 8000 ~/ widget.fps),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _c,
            child: Image.asset(
              'assets/images/fx/${widget.sheet}.webp',
              width: widget.size * 8,
              height: widget.size,
              fit: BoxFit.fill,
              excludeFromSemantics: true,
            ),
            builder: (_, child) => OverflowBox(
              alignment: Alignment.topLeft,
              maxWidth: widget.size * 8,
              child: Transform.translate(offset: Offset(-widget.size * (_c.value * 8).floor().clamp(0, 7), 0), child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

/// One line of text that shrinks to fit instead of being cut off.
class FitText extends StatelessWidget {
  const FitText(this.text, {super.key, required this.style, this.alignment = Alignment.centerLeft});
  final String text;
  final TextStyle style;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(text, maxLines: 1, softWrap: false, style: style),
  );
}
