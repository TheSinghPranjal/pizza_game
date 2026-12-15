import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../kitchen/domain/kitchen_task.dart';
import '../../pizza_builder/presentation/pizza_painter.dart';
import '../../pizza_builder/presentation/sprites.dart';

/// Which station the workbench shows.
final stationProvider = StateProvider<StationId>((_) => StationId.dough);

/// Names parts of the kitchen so the guide can point at them.
class TargetKeys {
  final _keys = <String, GlobalKey>{};
  GlobalKey call(String name) => _keys.putIfAbsent(name, () => GlobalKey(debugLabel: name));
  GlobalKey? find(String name) => _keys[name];
}

final targetKeysProvider = Provider<TargetKeys>((_) => TargetKeys());

final pizzaArtProvider = Provider.autoDispose<PizzaArt>((ref) {
  final c = ref.watch(catalogProvider);
  return PizzaArt(ref.watch(spritesProvider), (id) => (c.ingredient(id).preparedAsset, c.ingredient(id).cookedAsset));
});

/// Dragging a bowl's contents, or a boxed pizza.
class IngredientDrag {
  const IngredientDrag(this.id);
  final String id;
}

class BoxDrag {
  const BoxDrag(this.pizzaId);
  final String pizzaId;
}

/// Ring that follows a task using only the clock.
class TaskRing extends ConsumerWidget {
  const TaskRing({super.key, required this.task, required this.size, this.stepOnly = false, this.child});
  final KitchenTask task;
  final double size;
  final bool stepOnly;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _RingPainter(task, ref.read(gameProvider.notifier).clock, stepOnly, task.status, task.stepWork),
      child: Center(child: child),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.task, this.clock, this.stepOnly, this.status, this.work) : super(repaint: clock);
  final KitchenTask task;
  final ValueNotifier<int> clock;
  final bool stepOnly;
  final TaskStatus status;
  final double work;

  @override
  void paint(Canvas canvas, Size size) {
    final v = stepOnly ? task.stepProgress(clock.value) : task.progress(clock.value), w = size.width * .1;
    final box = (Offset.zero & size).deflate(w / 2 + 1),
        line = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(
        box,
        0,
        2 * math.pi,
        false,
        line
          ..strokeWidth = w + 5
          ..color = Palette.ink,
      )
      ..drawArc(
        box,
        0,
        2 * math.pi,
        false,
        line
          ..strokeWidth = w
          ..color = Palette.cream,
      )
      ..drawArc(box, -math.pi / 2, 2 * math.pi * v, false, line..color = status == TaskStatus.ready ? Palette.basil : Palette.cheese);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.task != task || old.status != status || old.work != work;
}

/// Gentle repeating pulse for things that want attention.
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.child, this.on = true, this.amount = .07});
  final Widget child;
  final bool on;
  final double amount;

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    if (widget.on) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(Pulse old) {
    super.didUpdateWidget(old);
    if (widget.on && !_c.isAnimating) _c.repeat(reverse: true);
    if (!widget.on && _c.isAnimating) _c.animateTo(0, duration: const Duration(milliseconds: 120));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _c.drive(CurveTween(curve: Curves.easeInOut)).drive(Tween(begin: 1, end: 1 + widget.amount)),
    child: widget.child,
  );
}
