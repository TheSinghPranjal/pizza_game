import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/constants/tuning.dart';
import '../../../shared/widgets/sketch.dart';
import '../../kitchen/domain/kitchen_task.dart';
import '../../orders/domain/order.dart';
import '../../pizza_builder/presentation/pizza_painter.dart';
import '../../restaurant/domain/restaurant_game_controller.dart';
import '../../restaurant/presentation/kitchen_shared.dart';

/// Every oven, always visible, with a bake gauge per pizza.
class OvenPanel extends ConsumerWidget {
  const OvenPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(gameProvider);
    if (view == null) return const SizedBox.shrink();
    final g = view.game, queue = view.session.ovenQueue.length;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Row(
          key: ref.read(targetKeysProvider)('oven'),
          children: [
            for (var i = 0; i < g.oven.ovenCount; i++)
              Expanded(
                child: _Oven(index: i, game: g, revision: view.revision),
              ),
          ],
        ),
        if (queue > 0)
          Positioned(
            left: 0,
            top: 0,
            child: SketchPanel(
              scale: 3,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Text('$queue waiting', style: Type.title(28, color: context.skin.tomato)),
            ),
          ),
      ],
    );
  }
}

class _Oven extends ConsumerWidget {
  const _Oven({required this.index, required this.game, required this.revision});
  final int index;
  final RestaurantGameController game;
  final int revision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slots = game.oven.slotsPerOven, tasks = [for (var s = 0; s < slots; s++) game.oven.taskAt(index, s)], busy = tasks.any((t) => t != null);
    return FittedBox(
      child: SizedBox(
        width: 640,
        height: 590,
        child: Stack(
          children: [
            Positioned(left: 0, top: 0, child: Image.asset('assets/images/equipment/oven.webp', width: 640, height: 520, excludeFromSemantics: true)),
            if (busy) ...const [
              Positioned(left: 150, top: 180, child: SpriteLoop('flame', size: 130)),
              Positioned(left: 360, top: 180, child: SpriteLoop('flame', size: 130, fps: 9)),
            ],
            for (final (s, t) in tasks.indexed)
              if (t != null)
                Positioned(
                  key: ValueKey(t.taskId),
                  left: slots == 1 ? 145 : 112 + s * 208,
                  top: slots == 1 ? 225 : 270,
                  width: slots == 1 ? 350 : 206,
                  height: slots == 1 ? 365 : 320,
                  child: _Baking(task: t, game: game),
                ),
            Positioned(
              left: 98,
              top: 94,
              width: 444,
              height: 396,
              child: IgnorePointer(
                child: ClipRect(child: _Door(signature: tasks.map((t) => t?.taskId).join())),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Drops over the opening and lifts again whenever something goes in or out.
class _Door extends StatefulWidget {
  const _Door({required this.signature});
  final String signature;
  @override
  State<_Door> createState() => _DoorState();
}

class _DoorState extends State<_Door> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620), value: 1);
  }

  @override
  void didUpdateWidget(_Door old) {
    super.didUpdateWidget(old);
    if (old.signature != widget.signature) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) =>
        _c.value == 1 ? const SizedBox.shrink() : FractionalTranslation(translation: Offset(0, -math.max(0, _c.value - .25) * 1.45), child: child),
    child: Image.asset('assets/images/equipment/oven_door.webp', fit: BoxFit.fill, excludeFromSemantics: true),
  );
}

class _Baking extends ConsumerWidget {
  const _Baking({required this.task, required this.game});
  final KitchenTask task;
  final RestaurantGameController game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = game.session.pizza(task.pizzaId)!,
        o = game.session.order(p.orderId)!,
        n = ref.read(gameProvider.notifier),
        ready = task.status == TaskStatus.ready;
    return Pressable(
      quiet: true,
      label: 'Pizza for order ${o.orderNumber}',
      onTap: () => n.act((g) => g.removeFromOven(p.id)),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(
            bottom: 90,
            child: Pulse(
              on: ready,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(1, .58, 1),
                child: PizzaView(pizza: p, art: ref.watch(pizzaArtProvider), bake: () => game.oven.bakeLevel(p), clock: n.clock),
              ),
            ),
          ),
          if (ready) const Positioned(top: -50, child: SpriteLoop('steam', size: 130, fps: 8)),
          Positioned(left: 4, right: 4, bottom: 6, height: 78, child: CustomPaint(painter: _GaugePainter(game, p.id, o.spec.bake, n.clock))),
          Positioned(
            left: 0,
            bottom: 60,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              decoration: BoxDecoration(
                color: ready ? Palette.cheese : Palette.cream,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Palette.ink, width: 4),
              ),
              child: Text('#${o.orderNumber}', style: Type.title(38, color: Palette.ink)),
            ),
          ),
          if (ready) const Positioned(right: 0, bottom: 56, child: Pulse(amount: .2, child: GameIcon('bell', size: 70))),
        ],
      ),
    );
  }
}

/// Coloured bake zones with a moving marker and a star over the zone the guest wants.
class _GaugePainter extends CustomPainter {
  _GaugePainter(this.game, this.pizzaId, this.want, this.clock) : super(repaint: clock);
  final RestaurantGameController game;
  final String pizzaId;
  final BakePreference want;
  final ValueNotifier<int> clock;

  static const _max = 2.8;
  static const _zones = [
    (0.0, Tuning.lightFrom, Color(0xFFEADBB8)),
    (Tuning.lightFrom, Tuning.perfectFrom, Color(0xFFF6CF6B)),
    (Tuning.perfectFrom, Tuning.wellDoneFrom, Color(0xFF8DBB6C)),
    (Tuning.wellDoneFrom, Tuning.burntFrom, Color(0xFFD98A48)),
    (Tuning.burntFrom, _max, Color(0xFF5B3A2E)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = game.session.pizza(pizzaId);
    if (p == null) return;
    final bar = Rect.fromLTWH(0, size.height - 34, size.width, 30), r = RRect.fromRectAndRadius(bar, const Radius.circular(15));
    double x(double level) => (level / _max).clamp(0.0, 1.0) * size.width;
    canvas
      ..save()
      ..clipRRect(r);
    for (final (a, b, c) in _zones) {
      canvas.drawRect(Rect.fromLTRB(x(a), bar.top, x(b), bar.bottom), Paint()..color = c);
    }
    canvas.restore();
    final line = Paint()
          ..style = PaintingStyle.stroke
          ..color = Palette.ink
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round,
        z = _zones[want.index + 1];
    canvas
      ..drawRRect(r, line)
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x(z.$1), bar.top - 4, x(z.$2), bar.bottom + 4), const Radius.circular(9)), line..strokeWidth = 7);
    final m = x(game.oven.bakeLevel(p)),
        tip = Path()
          ..moveTo(m, bar.top + 12)
          ..lineTo(m - 17, bar.top - 18)
          ..lineTo(m + 17, bar.top - 18)
          ..close();
    canvas
      ..drawPath(tip, Paint()..color = Palette.tomato)
      ..drawPath(tip, line..strokeWidth = 5);
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.pizzaId != pizzaId;
}
