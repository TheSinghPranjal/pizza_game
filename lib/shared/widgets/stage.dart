import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Lays its child out on a logical stage of at least 1920 × 1080 and scales it to fit.
/// Wider screens get extra width and squarer ones extra height; nothing is stretched.
class Stage extends StatelessWidget {
  const Stage({super.key, required this.background, required this.builder, this.alignment = Alignment.center});

  final String background;
  final Alignment alignment;
  final Widget Function(BuildContext context, Size stage) builder;

  static const reference = Size(1920, 1080);

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(
        'assets/images/background/$background.webp',
        fit: BoxFit.cover,
        alignment: alignment,
        color: context.skin.scenery,
        colorBlendMode: BlendMode.modulate,
        excludeFromSemantics: true,
        gaplessPlayback: true,
      ),
      SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: LayoutBuilder(
          builder: (context, box) {
            final u = math.min(box.maxWidth / reference.width, box.maxHeight / reference.height);
            if (u <= 0) return const SizedBox.shrink();
            final size = Size(box.maxWidth / u, box.maxHeight / u);
            return StageScale(
              scale: u,
              child: FittedBox(
                child: SizedBox.fromSize(
                  size: size,
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(size: size, padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero, textScaler: TextScaler.noScaling),
                    child: Builder(builder: (context) => builder(context, size)),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}

/// Screen pixels per stage pixel, for overlays that live outside the stage.
class StageScale extends InheritedWidget {
  const StageScale({super.key, required this.scale, required super.child});
  final double scale;
  static double of(BuildContext c) => c.getInheritedWidgetOfExactType<StageScale>()?.scale ?? 1;
  @override
  bool updateShouldNotify(StageScale old) => old.scale != scale;
}

/// Shows [child], laid out in stage pixels, over the current screen.
Future<T?> showStageDialog<T>(BuildContext context, {required WidgetBuilder builder, bool dismissible = true}) => showDialog<T>(
  context: context,
  barrierDismissible: dismissible,
  barrierColor: const Color(0x884B352A),
  builder: (context) => LayoutBuilder(
    builder: (context, box) {
      final u = math.min(box.maxWidth / Stage.reference.width, box.maxHeight / Stage.reference.height);
      return FittedBox(
        child: SizedBox(
          width: box.maxWidth / u,
          height: box.maxHeight / u,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
            child: Stack(
              children: [
                if (dismissible)
                  Positioned.fill(
                    child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => Navigator.pop(context)),
                  ),
                Center(
                  child: Material(
                    type: MaterialType.transparency,
                    child: Builder(builder: builder),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  ),
);

/// Dims everything, including the strips beside a notch that lie outside the stage.
class Scrim extends StatelessWidget {
  const Scrim({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {},
    child: CustomPaint(painter: const _ScrimPainter(), child: child),
  );
}

class _ScrimPainter extends CustomPainter {
  const _ScrimPainter();
  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect((Offset.zero & size).inflate(2000), Paint()..color = const Color(0x884B352A));
  @override
  bool shouldRepaint(_ScrimPainter old) => false;
}
