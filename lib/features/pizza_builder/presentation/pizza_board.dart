import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/animations/fx_layer.dart';
import '../../../shared/widgets/sketch.dart';
import '../../../shared/widgets/stage.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../orders/domain/order.dart';
import '../../restaurant/domain/restaurant_game_controller.dart';
import '../../restaurant/presentation/kitchen_shared.dart';
import '../domain/pizza.dart';
import 'pizza_painter.dart';

/// The centre of the kitchen: build, cut and box the active order's pizza.
class PizzaBoard extends ConsumerStatefulWidget {
  const PizzaBoard({super.key});

  @override
  ConsumerState<PizzaBoard> createState() => _PizzaBoardState();
}

class _PizzaBoardState extends ConsumerState<PizzaBoard> with SingleTickerProviderStateMixin {
  int? _moving;
  Offset? _last;
  Offset? _sliceFrom;
  final _boardKey = GlobalKey();
  late final AnimationController _cutter;

  @override
  void initState() {
    super.initState();
    _cutter = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  }

  GameNotifier get _game => ref.read(gameProvider.notifier);

  @override
  void dispose() {
    _cutter.dispose();
    super.dispose();
  }

  /// Board pixels to the pizza's unit disc.
  Offset _unit(Offset local, double side, Pizza p) => (local - Offset(side / 2, side / 2)) / (side / 2 * .97 * _fill * p.size.scale);
  static const _fill = .86;

  void _spread(Offset at, double side, Pizza p, String id) {
    // Interpolate so a fast swipe still paints a continuous line.
    final from = _last ?? at, steps = math.max(1, ((at - from).distance / 40).ceil());
    for (var i = 1; i <= steps; i++) {
      final u = _unit(Offset.lerp(from, at, i / steps)!, side, p);
      if (u.distance <= 1) _game.act((g) => g.spreadSauce(id, u.dx, u.dy));
    }
    _last = at;
  }

  void _drop(Offset at, double side, Pizza p, String id) {
    final u = _unit(at, side, p), ing = ref.read(catalogProvider).ingredient(id);
    if (ing.isSauce) return _spread(at, side, p, id);
    final r = _game.act((g) => g.placeIngredient(id, u.dx, u.dy));
    if (r?.ok ?? false) _burst(at, ing);
  }

  void _burst(Offset at, Ingredient i) {
    final ctx = _boardKey.currentContext;
    if (ctx != null) {
      FxScope.of(ctx)?.at(ctx, at, i.isCheese ? FxKind.shred : FxKind.flour, count: i.isCheese ? 7 : 4, color: FoodColors.cheese[i.id] ?? Palette.cream);
    }
  }

  void _panStart(Offset at, double side, Pizza p, String? selected) {
    _last = at;
    if (p.stage == PizzaStage.cutting) {
      _sliceFrom = at;
      return;
    }
    if (p.stage != PizzaStage.assembling) return;
    final ing = selected == null ? null : ref.read(catalogProvider).ingredient(selected);
    if (ing?.isSauce ?? false) return _spread(at, side, p, selected!);
    final u = _unit(at, side, p), hit = p.placements.reversed.where((q) => (Offset(q.x, q.y) - u).distance < .15).firstOrNull;
    if (ing?.isCheese ?? false) {
      _drop(at, side, p, selected!);
    } else {
      _moving = hit?.id;
    }
  }

  void _panUpdate(Offset at, double side, Pizza p, String? selected) {
    if (p.stage != PizzaStage.assembling) return;
    if (_moving != null) {
      final u = _unit(at, side, p), q = p.placements.where((e) => e.id == _moving).firstOrNull;
      if (q != null) {
        // Preview only; the engine commits the move when the finger lifts.
        setState(() {
          q
            ..x = u.dx
            ..y = u.dy;
          p.revision++;
        });
      }
      _last = at;
      return;
    }
    if (selected == null) return;
    final ing = ref.read(catalogProvider).ingredient(selected);
    if (ing.isSauce) {
      _spread(at, side, p, selected);
    } else if (ing.isCheese && _last != null && (at - _last!).distance > side * .13) {
      _last = at;
      _drop(at, side, p, selected);
    }
  }

  void _panEnd(double side, Pizza p) {
    if (p.stage == PizzaStage.cutting && _sliceFrom != null && _last != null && (_last! - _sliceFrom!).distance > side * .22) _cut();
    if (_moving != null && _last != null) {
      final u = _unit(_last!, side, p), id = _moving!;
      _game.act((g) => g.movePlacement(id, u.dx, u.dy));
    }
    _moving = null;
    _last = _sliceFrom = null;
  }

  void _cut() {
    final r = _game.act((g) => g.cutPizza());
    if (r?.ok ?? false) _cutter.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(gameProvider), selected = ref.watch(selectedIngredientProvider), keys = ref.read(targetKeysProvider);
    if (view == null) return const SizedBox.shrink();
    final g = view.game, o = view.session.activeOrder, p = view.session.activePizza;
    return LayoutBuilder(
      builder: (context, box) {
        final side = math.min(box.maxWidth, box.maxHeight);
        return Center(
          child: SizedBox.square(
            dimension: side,
            child: Stack(
              key: _boardKey,
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Image.asset('assets/images/equipment/board.webp', width: side, height: side, cacheWidth: 900, excludeFromSemantics: true),
                KeyedSubtree(
                  key: keys('board'),
                  child: SizedBox.square(dimension: side * .4),
                ),
                if (p == null)
                  _Empty(game: g, hasOrder: o != null)
                else if (p.stage == PizzaStage.boxed)
                  _Boxed(side: side, pizza: p, order: o!)
                else if (p.stage == PizzaStage.baking || p.stage == PizzaStage.waitingForOven)
                  _Away(side: side, pizza: p)
                else ...[
                  DragTarget<IngredientDrag>(
                    onAcceptWithDetails: (d) {
                      final b = _boardKey.currentContext!.findRenderObject()! as RenderBox;
                      _last = null;
                      _drop(b.globalToLocal(d.offset), side, p, d.data.id);
                    },
                    builder: (_, _, _) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      // Start where the finger landed, so the piece under it is the one that moves.
                      dragStartBehavior: DragStartBehavior.down,
                      onTapUp: (d) {
                        _last = null;
                        if (p.stage == PizzaStage.cutting) {
                          if (p.plannedSlices > 0 && !p.isFullyCut) _cut();
                        } else if (selected != null) {
                          _drop(d.localPosition, side, p, selected);
                        }
                        _last = null;
                      },
                      onPanStart: (d) => _panStart(d.localPosition, side, p, selected),
                      onPanUpdate: (d) {
                        _panUpdate(d.localPosition, side, p, selected);
                        _last = p.stage == PizzaStage.cutting ? d.localPosition : _last;
                      },
                      onPanEnd: (_) => _panEnd(side, p),
                      onPanCancel: () => _panEnd(side, p),
                      child: SizedBox.square(
                        dimension: side,
                        child: Center(
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(p.id),
                            tween: Tween(begin: .7, end: 1),
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            builder: (_, s, child) => Transform.scale(scale: s, child: child),
                            child: SizedBox.square(
                              dimension: side * _fill,
                              child: PizzaView(pizza: p, art: ref.watch(pizzaArtProvider), bake: () => g.oven.bakeLevel(p), showGuides: true),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (o != null && o.spec.isHalfAndHalf && p.stage == PizzaStage.assembling)
                    IgnorePointer(
                      child: Container(
                        width: 5,
                        height: side * .82,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .65), borderRadius: BorderRadius.circular(3)),
                      ),
                    ),
                  if (p.stage == PizzaStage.cutting) _CutterSprite(animation: _cutter, side: side, pizza: p),
                ],
                ..._tools(g, p, o, selected, side, keys),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _tools(RestaurantGameController g, Pizza? p, CustomerOrder? o, String? selected, double side, TargetKeys keys) {
    if (p == null || o == null) return const [];
    final ready =
        p.stage == PizzaStage.assembling &&
        (p.sauceCoverage > .6) &&
        (o.spec.isFree || {o.spec.cheeseId, ...o.spec.toppings.map((t) => t.id)}.every((i) => p.countOf(i) >= o.spec.required(i) - 1));
    return [
      if (p.stage == PizzaStage.assembling) ...[
        Positioned(
          left: 0,
          top: 0,
          child: RoundButton(icon: 'undo', label: 'Undo', size: 108, quiet: true, onTap: p.history.isEmpty ? null : () => _game.act((g) => g.undo())),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: KeyedSubtree(
            key: keys('wand'),
            child: RoundButton(
              icon: 'wand',
              label: 'Place for me',
              color: 'yellow',
              size: 116,
              quiet: true,
              onTap: selected == null || ref.read(catalogProvider).ingredient(selected).isSauce ? null : () => _game.act((g) => g.autoPlace(selected)),
            ),
          ),
        ),
        Positioned(
          bottom: -4,
          right: 0,
          child: Pulse(
            on: ready,
            child: KeyedSubtree(
              key: keys('to_oven'),
              child: SketchButton(
                text: 'Bake',
                icon: 'flame',
                color: ready ? 'red' : 'cream',
                height: 112,
                quiet: true,
                onTap: p.sauceId == null ? null : () => _game.act((g) => g.sendToOven()),
              ),
            ),
          ),
        ),
      ],
      if (p.stage == PizzaStage.assembling || p.stage == PizzaStage.cutting)
        Positioned(
          left: 0,
          bottom: 0,
          child: RoundButton(icon: 'trash', label: 'Throw away', size: 100, quiet: true, onTap: _confirmDiscard),
        ),
      if (p.stage == PizzaStage.cutting && p.cuts == 0)
        Positioned(
          top: -8,
          child: KeyedSubtree(
            key: keys('slices'),
            child: SketchPanel(
              scale: 2.4,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Slices ', style: Type.title(34)),
                  for (final n in const [4, 6, 8, 10])
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Pressable(
                        quiet: true,
                        label: '$n slices',
                        onTap: () => _game.act((g) => g.planSlices(n)),
                        child: Container(
                          width: 84,
                          height: 84,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.plannedSlices == n ? Palette.cheese : Palette.paper,
                            border: Border.all(color: Palette.ink, width: 4),
                          ),
                          child: Text('$n', style: Type.title(42, color: Palette.ink)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      if (p.stage == PizzaStage.cutting && p.isFullyCut)
        Positioned(
          bottom: -4,
          child: Pulse(
            child: KeyedSubtree(
              key: keys('box'),
              child: SketchButton(text: 'Box it', icon: 'bag', color: 'green', height: 112, quiet: true, onTap: () => _game.act((g) => g.boxPizza())),
            ),
          ),
        ),
    ];
  }

  Future<void> _confirmDiscard() async {
    final yes = await showStageDialog<bool>(
      context,
      builder: (context) => SizedBox(
        width: 900,
        child: SketchPanel(
          padding: const EdgeInsets.all(50),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Start this pizza again?', textAlign: TextAlign.center, style: Type.title(60)),
              const SizedBox(height: 36),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SketchButton(text: 'Keep it', color: 'cream', height: 120, onTap: () => Navigator.pop(context, false)),
                  SketchButton(text: 'Start again', height: 120, onTap: () => Navigator.pop(context, true)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (yes ?? false) _game.act((g) => g.discardPizza());
  }
}

/// The cutter rolls along the next guide after each swipe.
class _CutterSprite extends StatelessWidget {
  const _CutterSprite({required this.animation, required this.side, required this.pizza});
  final Animation<double> animation;
  final double side;
  final Pizza pizza;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: animation,
      builder: (_, child) {
        if (!animation.isAnimating || pizza.plannedSlices == 0) return const SizedBox.shrink();
        final a = PizzaArt.cutAngle(pizza.cuts - 1, pizza.plannedSlices), t = animation.value * 2 - 1;
        return Transform.translate(offset: Offset(math.cos(a), math.sin(a)) * side * .42 * t + Offset(0, -side * .1), child: child);
      },
      child: Image.asset('assets/images/equipment/cutter.webp', height: side * .42, excludeFromSemantics: true),
    ),
  );
}

/// No pizza yet: choose a base from the rack, or go and roll one.
class _Empty extends ConsumerWidget {
  const _Empty({required this.game, required this.hasOrder});
  final RestaurantGameController game;
  final bool hasOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rack = game.session.doughRack, spec = game.session.activeOrder?.spec;
    if (!hasOrder) return const SizedBox.shrink();
    if (rack.isEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RawIcon('dough', size: 150),
          Text('Roll a base first', style: Type.title(44, color: Palette.ink)),
          const SizedBox(height: 12),
          SketchButton(text: 'Roll dough', icon: 'hand', color: 'yellow', onTap: () => ref.read(stationProvider.notifier).state = StationId.dough),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Choose a base', style: Type.title(44, color: Palette.ink)),
        const SizedBox(height: 10),
        SizedBox(
          width: 560,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              for (final d in rack)
                Pressable(
                  quiet: true,
                  label: '${d.size.name} base',
                  onTap: () => ref.read(gameProvider.notifier).act((g) => g.placeBase(d.id)),
                  child: Pulse(
                    on: spec != null && (spec.isFree || d.size == spec.size && d.crust == spec.crust),
                    child: DoughDisc(size: d.size, crust: d.crust, width: 170),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class DoughDisc extends StatelessWidget {
  const DoughDisc({super.key, required this.size, required this.crust, required this.width});
  final PizzaSize size;
  final CrustType crust;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: width,
    child: CustomPaint(
      painter: _DiscPainter(size, crust),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(size.name[0].toUpperCase(), style: Type.title(width * .3, color: Palette.ink)),
            if (crust != CrustType.regular) Text(crust.name, style: Type.body(width * .145, color: Palette.ink)),
          ],
        ),
      ),
    ),
  );
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.size, this.crust);
  final PizzaSize size;
  final CrustType crust;

  @override
  void paint(Canvas canvas, Size box) {
    final c = box.center(Offset.zero), r = box.width / 2 * .96 * size.scale;
    canvas
      ..drawPath(wobblyCircle(c + Offset(0, r * .05), r, 4), Paint()..color = const Color(0x40502E1E))
      ..drawPath(wobblyCircle(c, r, 4), Paint()..color = FoodColors.crust(.2))
      ..drawPath(wobblyCircle(c, r * (1 - PizzaArt.rim(crust)), 5), Paint()..color = const Color(0xFFFBF0D4))
      ..drawPath(
        wobblyCircle(c, r, 4),
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
  }

  @override
  bool shouldRepaint(_DiscPainter old) => old.size != size || old.crust != crust;
}

class _Away extends StatelessWidget {
  const _Away({required this.side, required this.pizza});
  final double side;
  final Pizza pizza;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SpriteLoop('flame', size: 150),
      Text(pizza.stage == PizzaStage.baking ? 'Baking nicely' : 'Waiting for an oven', style: Type.title(46, color: Palette.ink)),
      SizedBox(
        width: side * .62,
        child: Text('Prepare something else, or pick another guest', textAlign: TextAlign.center, style: Type.body(31, color: Palette.ink)),
      ),
    ],
  );
}

class _Boxed extends ConsumerWidget {
  const _Boxed({required this.side, required this.pizza, required this.order});
  final double side;
  final Pizza pizza;
  final CustomerOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.read(catalogProvider).customer(order.spec.customerId).name, u = StageScale.of(context);
    Widget img(String n, double w) => Image.asset('assets/images/equipment/$n.webp', width: w, height: w, excludeFromSemantics: true);
    return Stack(
      alignment: Alignment.center,
      children: [
        img('box_open', side * .74),
        SizedBox.square(
          dimension: side * .6,
          child: PizzaView(pizza: pizza, art: ref.watch(pizzaArtProvider), bake: () => pizza.bakeLevel),
        ),
        TweenAnimationBuilder<double>(
          key: ValueKey(pizza.id),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeInCubic,
          builder: (_, t, child) => Transform(alignment: Alignment.topCenter, transform: Matrix4.diagonal3Values(1, t, 1), child: child),
          child: Draggable<BoxDrag>(
            data: BoxDrag(pizza.id),
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: Transform.translate(
              offset: Offset(-130 * u, -130 * u),
              child: IgnorePointer(child: img('box_closed', 260 * u)),
            ),
            childWhenDragging: Opacity(opacity: .35, child: img('box_closed', side * .74)),
            child: img('box_closed', side * .74),
          ),
        ),
        Positioned(
          bottom: -4,
          child: Pulse(
            child: KeyedSubtree(
              key: ref.read(targetKeysProvider)('serve'),
              child: SketchButton(
                text: 'Serve $name',
                icon: 'bell',
                color: 'green',
                height: 116,
                quiet: true,
                onTap: () => ref.read(gameProvider.notifier).act((g) => g.servePizza(pizza.id, order.id)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
