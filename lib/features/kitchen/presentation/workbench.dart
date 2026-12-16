import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/animations/fx_layer.dart';
import '../../../shared/widgets/sketch.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../orders/domain/order.dart';
import '../../pizza_builder/presentation/pizza_board.dart';
import '../../pizza_builder/presentation/pizza_painter.dart';
import '../../restaurant/domain/game_event.dart';
import '../../restaurant/domain/restaurant_game_controller.dart';
import '../../restaurant/presentation/kitchen_shared.dart';
import '../domain/kitchen_task.dart';

const _stationArt = {
  StationId.dough: ('assets/images/ingredients/raw/dough.webp', 'Dough'),
  StationId.cheese: ('assets/images/equipment/grater.webp', 'Cheese'),
  StationId.vegetable: ('assets/images/ingredients/raw/tomato.webp', 'Chop'),
  StationId.sauce: ('assets/images/ingredients/raw/tomato_sauce.webp', 'Sauce'),
  StationId.meat: ('assets/images/equipment/pan.webp', 'Meat'),
};

/// Tabs for every preparation station. Each shows its own job at all times.
class StationStrip extends ConsumerWidget {
  const StationStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(gameProvider), selected = ref.watch(stationProvider), keys = ref.read(targetKeysProvider);
    if (view == null) return const SizedBox.shrink();
    return Row(
      children: [
        for (final s in _stationArt.keys.where(view.session.level.stations.contains))
          Expanded(
            child: KeyedSubtree(
              key: keys('station:${s.name}'),
              child: _StationTab(
                station: s,
                task: view.game.preparation.current(s),
                selected: s == selected,
                onTap: () => ref.read(stationProvider.notifier).state = s,
              ),
            ),
          ),
      ],
    );
  }
}

class _StationTab extends StatelessWidget {
  const _StationTab({required this.station, required this.task, required this.selected, required this.onTap});
  final StationId station;
  final KitchenTask? task;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (art, name) = _stationArt[station]!;
    final t = task, ready = t?.status == TaskStatus.ready;
    final picture = Image.asset(art, width: 84, height: 84, cacheHeight: 200, excludeFromSemantics: true);
    return Pressable(
      onTap: onTap,
      label: '$name station',
      child: AnimatedSlide(
        offset: Offset(0, selected ? .05 : 0),
        duration: const Duration(milliseconds: 140),
        child: SketchPanel(
          kind: selected ? PanelKind.paper : PanelKind.cream,
          scale: 2.4,
          opacity: selected ? 1 : .9,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Pulse(
                on: ready,
                amount: .14,
                child: SizedBox.square(
                  dimension: 88,
                  child: t == null || t.taskType == TaskType.dough
                      ? Center(child: picture)
                      : TaskRing(task: t, size: 88, child: ready ? const GameIcon('check', size: 56) : RawIcon(t.ingredientId!, size: 56)),
                ),
              ),
              Text(name, style: Type.title(28, color: selected ? context.skin.tomato : null)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The large work area for the chosen station.
class Workbench extends ConsumerWidget {
  const Workbench({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(gameProvider), station = ref.watch(stationProvider);
    if (view == null) return const SizedBox.shrink();
    return SketchPanel(
      kind: PanelKind.wood,
      scale: 1.6,
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
      child: Column(
        children: [
          SizedBox(
            height: 128,
            child: station == StationId.dough ? _DoughHeader(view: view) : _RawPicker(view: view, station: station),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: KeyedSubtree(
              key: ref.read(targetKeysProvider)('bench'),
              child: station == StationId.dough ? DoughBench(game: view.game) : _TaskArea(view: view, station: station),
            ),
          ),
        ],
      ),
    );
  }
}

/// Raw food for this station. An empty crate orders more.
class _RawPicker extends ConsumerWidget {
  const _RawPicker({required this.view, required this.station});
  final GameView view;
  final StationId station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(catalogProvider), need = {...?view.session.activeOrder?.spec.ingredientIds};
    final ids = [
      for (final i in view.session.level.ingredients)
        if (c.ingredient(i).prep.station == station) i,
    ];
    ids.sort((a, b) => (need.contains(a) ? 0 : 1) - (need.contains(b) ? 0 : 1));
    return ListView(
      scrollDirection: Axis.horizontal,
      children: [for (final id in ids) RawCrate(view: view, id: id, needed: need.contains(id))],
    );
  }
}

class RawCrate extends ConsumerWidget {
  const RawCrate({super.key, required this.view, required this.id, this.needed = false});
  final GameView view;
  final String id;
  final bool needed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = view.game,
        n = g.inventory.raw(id),
        item = g.catalog.ingredient(id),
        delivery = g.deliveryOf(id),
        cost = g.restockCost(id),
        notifier = ref.read(gameProvider.notifier);
    final current = g.preparation.current(item.prep.station)?.ingredientId == id;
    return Pressable(
      key: item.isDough ? ref.read(targetKeysProvider)('dough_take') : ref.read(targetKeysProvider)('raw:$id'),
      quiet: true,
      label: '${item.name}, $n raw',
      onTap: () => notifier.act(
        (g) => n == 0
            ? g.restock(id)
            : item.isDough
            ? g.takeDough()
            : g.startPreparation(id),
      ),
      child: Container(
        width: 124,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: current ? Palette.cheese : Palette.cream.withValues(alpha: needed ? .95 : .6),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Palette.ink.withValues(alpha: current || needed ? 1 : .4), width: 4),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 4,
              child: Opacity(opacity: n == 0 ? .35 : 1, child: RawIcon(id, size: 82)),
            ),
            if (delivery != null)
              Positioned(
                top: 6,
                child: TaskRing(task: delivery, size: 78, child: const GameIcon('cart', size: 46)),
              )
            else if (n == 0)
              const Positioned(top: 18, child: Pulse(child: GameIcon('cart', size: 60))),
            Positioned(
              bottom: 4,
              child: n == 0 && delivery == null
                  ? Row(
                      children: [
                        if (cost > 0) const GameIcon('coin', size: 26),
                        Text(cost > 0 && view.session.purse >= cost ? ' $cost' : 'Free', style: Type.title(26, color: Palette.ink)),
                      ],
                    )
                  : Text('$n left', style: Type.body(24, color: Palette.ink)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows whatever the current step needs. Entirely driven by the preparation data.
class _TaskArea extends ConsumerWidget {
  const _TaskArea({required this.view, required this.station});
  final GameView view;
  final StationId station;

  static const _idle = {
    StationId.cheese: 'Pick a cheese to grate',
    StationId.vegetable: 'Pick something to chop',
    StationId.sauce: 'Pick a sauce to cook',
    StationId.meat: 'Pick something to prepare',
  };
  static const _hint = {
    StepType.add: 'Put everything in the pot',
    StepType.stir: 'Stir in circles',
    StepType.grate: 'Rub up and down',
    StepType.chop: 'Swipe or tap to cut',
    StepType.cook: 'Cooking by itself',
    StepType.simmer: 'Simmering by itself',
    StepType.drain: 'Draining by itself',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = view.game.preparation.current(station), notifier = ref.read(gameProvider.notifier);
    if (t == null) return _Idle(station: station, text: _idle[station]!);
    final item = view.game.catalog.ingredient(t.ingredientId!), ready = t.status == TaskStatus.ready;
    final area = switch (t.step.type) {
      StepType.chop => ChopBench(key: ValueKey(t.taskId), task: t, item: item),
      StepType.grate => GrateBench(key: ValueKey(t.taskId), task: t, item: item),
      StepType.drain || StepType.cook => _PanBench(task: t, item: item),
      _ => PotBench(key: ValueKey(t.taskId), task: t, item: item),
    };
    return Stack(
      children: [
        Positioned.fill(child: area),
        if (!ready)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Text(
                _hint[t.step.type] ?? '',
                textAlign: TextAlign.center,
                style: Type.title(34, color: Palette.cream).copyWith(shadows: Type.outline()),
              ),
            ),
          ),
        if (!ready && t.stepIndex == 0 && t.stepWork == 0 && !t.step.type.isTimed)
          Positioned(
            right: 0,
            bottom: 0,
            child: RoundButton(icon: 'close', label: 'Put back', size: 84, quiet: true, onTap: () => notifier.act((g) => g.cancelPreparation(station))),
          ),
        if (ready)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Pulse(
                child: SketchButton(
                  text: 'Collect +${t.outputQuantity}',
                  icon: 'check',
                  color: 'green',
                  height: 112,
                  quiet: true,
                  onTap: () => notifier.act((g) => g.collect(station)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Idle extends StatefulWidget {
  const _Idle({required this.station, required this.text});
  final StationId station;
  final String text;

  @override
  State<_Idle> createState() => _IdleState();
}

class _IdleState extends State<_Idle> {
  @override
  Widget build(BuildContext context) {
    final art = switch (widget.station) {
      StationId.cheese => 'grater',
      StationId.sauce => 'pot_front',
      StationId.meat => 'pan',
      _ => 'chopping_board',
    };
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Opacity(opacity: .8, child: Image.asset('assets/images/equipment/$art.webp', excludeFromSemantics: true)),
          ),
        ),
        IgnorePointer(
          child: Text(
            widget.text,
            textAlign: TextAlign.center,
            style: Type.title(42, color: Palette.cream).copyWith(shadows: Type.outline()),
          ),
        ),
        _CollectedFlash(station: widget.station),
      ],
    );
  }
}

/// "+10" with the finished food, after a batch lands in its bowl.
class _CollectedFlash extends ConsumerStatefulWidget {
  const _CollectedFlash({required this.station});
  final StationId station;
  @override
  ConsumerState<_CollectedFlash> createState() => _CollectedFlashState();
}

class _CollectedFlashState extends ConsumerState<_CollectedFlash> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final GameNotifier _game = ref.read(gameProvider.notifier);
  Ingredient? _item;
  int _n = 0;

  static (String, int, DateTime)? _latest;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    _game.addEventListener(_on);
    // The batch that just emptied this bench finished a frame before we appeared.
    final l = _latest;
    if (l != null && DateTime.now().difference(l.$3).inMilliseconds < 200) _show(l.$1, l.$2);
  }

  void _on(GameEvent e) {
    if (e.type != GameEventType.stockCollected || e.id == null) return;
    _latest = (e.id!, e.value.toInt(), DateTime.now());
    if (mounted) _show(e.id!, e.value.toInt());
  }

  void _show(String id, int n) {
    final item = ref.read(catalogProvider).ingredient(id);
    if (item.prep.station != widget.station) return;
    _item = item;
    _n = n;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _game.removeEventListener(_on);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final i = _item;
        if (i == null || !_c.isAnimating) return const SizedBox.shrink();
        final t = _c.value;
        return Opacity(
          opacity: t < .75 ? 1 : (1 - t) * 4,
          child: Transform.translate(
            offset: Offset(0, 40 - 130 * Curves.easeOut.transform(t)),
            child: Transform.scale(
              scale: Curves.elasticOut.transform(math.min(1, t * 2.2)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(i.bowlAsset, width: 190, excludeFromSemantics: true),
                  Text(
                    '+$_n',
                    style: Type.title(78, color: Palette.cheese).copyWith(shadows: Type.outline(Palette.ink, 4)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Cuts the raw picture into strips, cubes or leaves as the player swipes.
class ChopBench extends ConsumerStatefulWidget {
  const ChopBench({super.key, required this.task, required this.item});
  final KitchenTask task;
  final Ingredient item;
  @override
  ConsumerState<ChopBench> createState() => _ChopBenchState();
}

class _ChopBenchState extends ConsumerState<ChopBench> with SingleTickerProviderStateMixin {
  late final AnimationController _knife;

  @override
  void initState() {
    super.initState();
    _knife = AnimationController(vsync: this, duration: const Duration(milliseconds: 170));
  }

  double _travel = 0;
  bool _cutThisStroke = false;

  @override
  void dispose() {
    _knife.dispose();
    super.dispose();
  }

  void _chop(Offset at) {
    _cutThisStroke = true;
    _travel = 0;
    _knife.forward(from: 0);
    ref.read(gameProvider.notifier).act((g) => g.chop(widget.item.prep.station));
    final leafy = widget.item.prep.cutPattern == CutPattern.pluck;
    FxScope.of(context)?.at(context, at, FxKind.crumb, count: 7, color: leafy ? Palette.basil : _juice[widget.item.id] ?? Palette.cream);
  }

  static const _juice = {
    'tomato': Color(0xFFDD5A43),
    'onion': Color(0xFFD79BBB),
    'capsicum': Color(0xFF76B257),
    'jalapeno': Color(0xFF76B257),
    'olive': Color(0xFF5B4A5E),
    'corn': Color(0xFFF5CF58),
    'pineapple': Color(0xFFEEB749),
    'pepperoni': Color(0xFFBF4A3D),
    'ham': Color(0xFFEF9F94),
    'bacon': Color(0xFFCF5C4C),
    'mushroom': Color(0xFFE8CFAE),
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final h = box.maxHeight, size = math.min(h * .62, 250.0), total = widget.task.step.work, done = widget.task.stepWork;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => _chop(d.localPosition),
        onPanStart: (_) {
          _cutThisStroke = false;
          _travel = 0;
        },
        onPanUpdate: (d) {
          _travel += d.delta.distance;
          if (_travel > (_cutThisStroke ? 150 : 70)) _chop(d.localPosition);
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(top: 34, child: Image.asset('assets/images/equipment/chopping_board.webp', fit: BoxFit.contain, excludeFromSemantics: true)),
            Padding(
              padding: const EdgeInsets.only(top: 34),
              child: _CutFood(item: widget.item, size: size, done: done.round(), total: total.round()),
            ),
            AnimatedBuilder(
              animation: _knife,
              builder: (_, child) {
                final x = _CutFood.nextCut(widget.item.prep.cutPattern, done.round(), total.round(), size), dip = math.sin(_knife.value * math.pi);
                return Transform.translate(
                  offset: Offset(x + 34, -size * .05 + dip * 46),
                  child: Transform.rotate(angle: .24 - dip * .2, child: child),
                );
              },
              child: IgnorePointer(
                child: Transform.flip(flipY: true, child: Image.asset('assets/images/equipment/knife.webp', height: size * 1.15, excludeFromSemantics: true)),
              ),
            ),
            Positioned(
              left: 70,
              right: 70,
              bottom: 4,
              child: SketchBar(value: done / total, color: Palette.cheese),
            ),
          ],
        ),
      );
    },
  );
}

class _CutFood extends StatelessWidget {
  const _CutFood({required this.item, required this.size, required this.done, required this.total});
  final Ingredient item;
  final double size;
  final int done;
  final int total;

  static (int, int) _grid(CutPattern p, int total) => switch (p) {
    CutPattern.dice => ((total / 2).ceil() + 1, total ~/ 2 + 1),
    CutPattern.strip => (1, total + 1),
    _ => (total + 1, 1),
  };

  static double nextCut(CutPattern p, int done, int total, double size) {
    final (cols, _) = _grid(p, total);
    final i = math.min(done, cols - 1);
    return p == CutPattern.strip || p == CutPattern.pluck ? size * .1 : (i + 1) / cols * size - size / 2 + (done - cols / 2) * 4;
  }

  @override
  Widget build(BuildContext context) {
    final pattern = item.prep.cutPattern;
    final (cols, rows) = _grid(pattern, total);
    if (pattern == CutPattern.pluck) {
      // The sprig shrinks as whole leaves come away around it.
      return SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AnimatedScale(
              scale: 1 - .75 * done / total,
              duration: const Duration(milliseconds: 160),
              child: Image.asset(item.rawAsset, width: size, excludeFromSemantics: true),
            ),
            for (var i = 0; i < total; i++)
              AnimatedSlide(
                key: ValueKey(i),
                offset: i < done ? Offset(math.cos(i * 2.4) * 1.5, math.sin(i * 2.4) * .8) : Offset.zero,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: i < done ? 1 : 0,
                  duration: const Duration(milliseconds: 80),
                  child: Transform.rotate(
                    angle: i * 1.3,
                    child: PieceIcon(item.preparedAsset!, size: size * .42),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    final art = Image.asset(item.rawAsset, width: size, height: size, fit: BoxFit.fill, excludeFromSemantics: true, gaplessPlayback: true);
    final colCuts = math.min(done, cols - 1), rowCuts = pattern == CutPattern.strip ? done : math.max(0, done - (cols - 1));
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var r = 0; r < rows; r++)
            for (var c = 0; c < cols; c++)
              () {
                // A piece drifts only past cuts that have been made.
                final dx = (math.min(c, colCuts) - colCuts / 2) * 13, dy = (math.min(r, rowCuts) - rowCuts / 2) * 13;
                return AnimatedContainer(
                  key: ValueKey(r * cols + c),
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  transform: Matrix4.translationValues(dx, dy, 0),
                  child: ClipRect(clipper: _CellClip(c / cols, r / rows, (c + 1) / cols, (r + 1) / rows), child: art),
                );
              }(),
        ],
      ),
    );
  }
}

class _CellClip extends CustomClipper<Rect> {
  const _CellClip(this.l, this.t, this.r, this.b);
  final double l, t, r, b;
  @override
  Rect getClip(Size s) => Rect.fromLTRB(l * s.width, t * s.height, r * s.width, b * s.height);
  @override
  bool shouldReclip(_CellClip o) => o.l != l || o.t != t || o.r != r || o.b != b;
}

/// Rub the block along the grater; shreds fall into the bowl.
class GrateBench extends ConsumerStatefulWidget {
  const GrateBench({super.key, required this.task, required this.item});
  final KitchenTask task;
  final Ingredient item;
  @override
  ConsumerState<GrateBench> createState() => _GrateBenchState();
}

class _GrateBenchState extends ConsumerState<GrateBench> {
  double _y = .35;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final h = box.maxHeight, gh = h * .94, gw = gh * .68, v = widget.task.stepProgress(0), left = box.maxWidth * .34 - gw / 2;
      void rub(Offset at, double dy) {
        setState(() => _y = ((at.dy - 60) / (h - 120)).clamp(.08, .82));
        ref.read(gameProvider.notifier).act((g) => g.grate(dy.abs() / (h * .55)));
        if (dy.abs() > 4) {
          FxScope.of(context)?.at(context, Offset(box.maxWidth * .56, h * .55), FxKind.shred, count: 2, color: FoodColors.cheese[widget.item.id]!);
        }
      }

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (d) => rub(d.localPosition, d.delta.dy),
        onTapUp: (d) => rub(d.localPosition, h * .3),
        child: Stack(
          children: [
            Positioned(
              left: left,
              bottom: 0,
              width: gw,
              height: gh,
              child: Image.asset('assets/images/equipment/grater.webp', fit: BoxFit.fill, excludeFromSemantics: true),
            ),
            Positioned(
              left: left + gw * .18,
              top: _y * (h - 120),
              child: Transform.rotate(angle: -.1, child: Image.asset(widget.item.rawAsset, width: 150 * (1 - v * .45), excludeFromSemantics: true)),
            ),
            Positioned(
              right: 6,
              bottom: 6,
              width: box.maxWidth * .42,
              child: Stack(
                children: [
                  Image.asset('assets/images/ingredients/bowls/empty.webp', excludeFromSemantics: true),
                  Opacity(opacity: v, child: Image.asset(widget.item.bowlAsset, excludeFromSemantics: true)),
                ],
              ),
            ),
            Positioned(
              right: 30,
              top: h * .22,
              width: box.maxWidth * .36,
              child: SketchBar(value: v, color: Palette.cheese),
            ),
          ],
        ),
      );
    },
  );
}

/// Adding, stirring and simmering.
class PotBench extends ConsumerStatefulWidget {
  const PotBench({super.key, required this.task, required this.item});
  final KitchenTask task;
  final Ingredient item;
  @override
  ConsumerState<PotBench> createState() => _PotBenchState();
}

class _PotBenchState extends ConsumerState<PotBench> {
  double _angle = -.6;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final t = widget.task, n = ref.read(gameProvider.notifier), ph = math.min(box.maxHeight * .80, 400.0), k = ph / 400, pw = 520 * k;
      final centre = Offset(box.maxWidth / 2, box.maxHeight - ph + 124 * k),
          adding = t.step.type == StepType.add,
          stirring = t.step.type == StepType.stir && t.status == TaskStatus.inProgress;
      final fill = adding && t.stepIndex == 0 ? t.addedItems.length / (t.step.items.length + 1) : 1.0;
      final pot = SizedBox(
        width: pw,
        height: ph,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: Image.asset('assets/images/equipment/pot_back.webp', fit: BoxFit.fill, excludeFromSemantics: true)),
            Positioned.fill(
              child: CustomPaint(painter: _SaucePainter(FoodColors.sauce[widget.item.id]!, fill, _angle, t.step.type == StepType.simmer, n.clock)),
            ),
            if (!adding)
              Positioned(
                left: pw / 2 - 40 * k + math.cos(_angle) * 130 * k,
                top: -150 * k + math.sin(_angle) * 34 * k,
                child: Transform.rotate(
                  angle: math.cos(_angle) * .3,
                  child: Image.asset('assets/images/equipment/spoon.webp', height: 300 * k, excludeFromSemantics: true),
                ),
              ),
            Positioned.fill(child: Image.asset('assets/images/equipment/pot_front.webp', fit: BoxFit.fill, excludeFromSemantics: true)),
            if (t.step.type == StepType.simmer) Positioned(left: pw / 2 - 80, top: -100 * k, child: const SpriteLoop('steam', size: 160, fps: 7)),
          ],
        ),
      );
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: !stirring
            ? null
            : (d) {
                Offset flat(Offset p) => Offset(p.dx - centre.dx, (p.dy - centre.dy) * 1.6);
                final a = flat(d.localPosition - d.delta).direction, b = flat(d.localPosition).direction;
                var turn = b - a;
                if (turn > math.pi) turn -= 2 * math.pi;
                if (turn < -math.pi) turn += 2 * math.pi;
                setState(() => _angle = b);
                n.act((g) => g.stir(turn.abs() / (2 * math.pi)));
              },
        onTapUp: !stirring
            ? null
            : (_) {
                setState(() => _angle += math.pi / 2);
                n.act((g) => g.stir(.25));
              },
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            DragTarget<String>(onAcceptWithDetails: (d) => n.act((g) => g.addSauceItem(d.data)), builder: (_, _, _) => pot),
            if (adding)
              Positioned(
                top: 38,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final i in t.step.items)
                      AnimatedOpacity(
                        opacity: t.addedItems.contains(i) ? .0 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: Pressable(
                          quiet: true,
                          label: 'Add $i',
                          onTap: t.addedItems.contains(i) ? null : () => n.act((g) => g.addSauceItem(i)),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Palette.cream,
                              shape: BoxShape.circle,
                              border: Border.all(color: Palette.ink, width: 4),
                            ),
                            child: RawIcon(i, size: 108),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (stirring)
              Positioned(
                left: 60,
                right: 60,
                bottom: 4,
                child: SketchBar(value: t.stepProgress(0), color: Palette.cheese),
              ),
            if (t.step.type == StepType.simmer && t.status != TaskStatus.ready)
              Positioned(
                right: 0,
                bottom: 10,
                child: TaskRing(task: t, stepOnly: true, size: 116, child: const GameIcon('clock', size: 64)),
              ),
          ],
        ),
      );
    },
  );
}

class _SaucePainter extends CustomPainter {
  _SaucePainter(this.color, this.fill, this.angle, this.bubbling, this.clock) : super(repaint: bubbling ? clock : null);
  final Color color;
  final double fill;
  final double angle;
  final bool bubbling;
  final ValueNotifier<int> clock;

  @override
  void paint(Canvas canvas, Size s) {
    if (fill <= 0) return;
    final k = s.width / 520,
        box = Rect.fromCenter(center: Offset(260 * k, (150 - 18 * fill) * k), width: 384 * k * (.82 + .18 * fill), height: 116 * k * (.7 + .3 * fill));
    canvas
      ..drawOval(box, Paint()..color = color)
      ..drawOval(
        box,
        Paint()
          ..color = Palette.ink.withValues(alpha: .45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * k,
      );
    final swirl = Paint()
      ..color = Colors.white.withValues(alpha: .35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6 * k
      ..strokeCap = StrokeCap.round;
    for (final d in [.75, .45]) {
      canvas.drawArc(Rect.fromCenter(center: box.center, width: box.width * d, height: box.height * d), angle - 2.2, 1.7, false, swirl);
    }
    if (!bubbling) return;
    final t = clock.value / 1000;
    for (var i = 0; i < 9; i++) {
      final p = (t * .9 + i * .37) % 1,
          a = i * 2.4,
          at = box.center + Offset(math.cos(a) * box.width * .36, math.sin(a) * box.height * .34),
          r = (6 + 13 * p) * k;
      canvas
        ..drawCircle(at, r, Paint()..color = Color.lerp(color, Colors.white, .28)!.withValues(alpha: 1 - p * .6))
        ..drawCircle(
          at,
          r,
          Paint()
            ..color = Palette.ink.withValues(alpha: .5 * (1 - p))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3 * k,
        );
    }
  }

  @override
  bool shouldRepaint(_SaucePainter old) => old.fill != fill || old.angle != angle || old.bubbling != bubbling;
}

class _PanBench extends StatelessWidget {
  const _PanBench({required this.task, required this.item});
  final KitchenTask task;
  final Ingredient item;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = math.min(box.maxWidth, box.maxHeight * 1.45), drain = task.step.type == StepType.drain, ready = task.status == TaskStatus.ready;
      return Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: w,
            height: w * .606,
            child: Stack(
              children: [
                Positioned.fill(child: Image.asset('assets/images/equipment/pan.webp', fit: BoxFit.fill, excludeFromSemantics: true)),
                for (final (i, o) in const [Offset(.16, .2), Offset(.32, .26), Offset(.2, .52)].indexed)
                  Positioned(
                    left: w * o.dx,
                    top: w * .606 * o.dy,
                    child: Transform.rotate(
                      angle: i * .9,
                      child: RawIcon(item.id, size: w * .2),
                    ),
                  ),
                if (!drain)
                  Positioned(
                    left: w * .18,
                    top: 0,
                    child: SpriteLoop('steam', size: w * .3),
                  ),
              ],
            ),
          ),
          if (!ready)
            Positioned(
              right: 0,
              bottom: 10,
              child: TaskRing(task: task, stepOnly: true, size: 116, child: const GameIcon('clock', size: 64)),
            ),
        ],
      );
    },
  );
}

class _DoughHeader extends ConsumerWidget {
  const _DoughHeader({required this.view});
  final GameView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = view.session.dough, n = ref.read(gameProvider.notifier);
    return Row(
      children: [
        RawCrate(view: view, id: 'dough', needed: d == null),
        if (d == null)
          Expanded(child: _Rack(view: view))
        else ...[
          for (final c in CrustType.values)
            Expanded(
              child: Pressable(
                label: '${c.name} crust',
                onTap: () => n.act((g) => g.setCrust(c)),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: d.crust == c ? Palette.cheese : Palette.cream.withValues(alpha: .75),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: Palette.ink, width: 4),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 74,
                        height: switch (c) {
                          CrustType.thin => 12.0,
                          CrustType.regular => 22,
                          CrustType.thick => 36,
                        },
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9C27E),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Palette.ink, width: 3),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(c.name, style: Type.body(25, color: Palette.ink)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _Rack extends StatelessWidget {
  const _Rack({required this.view});
  final GameView view;

  @override
  Widget build(BuildContext context) {
    final rack = view.session.doughRack;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (rack.isEmpty)
          Flexible(
            child: Text('Rolled bases wait here', textAlign: TextAlign.center, style: Type.body(28)),
          ),
        for (final d in rack)
          Flexible(
            child: FittedBox(
              child: DoughDisc(size: d.size, crust: d.crust, width: 120),
            ),
          ),
      ],
    );
  }
}

/// Roll to grow, flick up to toss, confirm when the ring matches.
class DoughBench extends ConsumerStatefulWidget {
  const DoughBench({super.key, required this.game});
  final RestaurantGameController game;
  @override
  ConsumerState<DoughBench> createState() => _DoughBenchState();
}

class _DoughBenchState extends ConsumerState<DoughBench> with SingleTickerProviderStateMixin {
  late final AnimationController _toss;

  @override
  void initState() {
    super.initState();
    _toss = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  }

  Offset? _pin;

  GameNotifier get _n => ref.read(gameProvider.notifier);

  @override
  void dispose() {
    _toss.dispose();
    super.dispose();
  }

  void _flip() {
    if (_toss.isAnimating || !(_n.act((g) => g.tossDough()) ?? false)) return;
    _toss.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.game.session.dough, want = widget.game.session.activeOrder?.spec;
    if (d == null) {
      return Center(
        child: Text(
          widget.game.session.doughRack.length >= widget.game.dough.rackCapacity ? 'The rack is full' : 'Tap the dough to start',
          style: Type.title(44, color: Palette.cream).copyWith(shadows: Type.outline()),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.maxHeight, centre = Offset(box.maxWidth / 2, side / 2);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (e) => setState(() => _pin = e.localPosition),
                onPanUpdate: (e) {
                  setState(() => _pin = e.localPosition);
                  _n.act((g) => g.rollDough(e.delta.dx / side * 1.5, e.delta.dy / side * 1.5));
                  if (e.delta.distance > 14) FxScope.of(context)?.at(context, e.localPosition, FxKind.flour, count: 1);
                },
                onPanEnd: (e) {
                  setState(() => _pin = null);
                  if (e.velocity.pixelsPerSecond.dy < -2600 && e.velocity.pixelsPerSecond.dx.abs() < 1200) _flip();
                },
                child: AnimatedBuilder(
                  animation: _toss,
                  builder: (_, _) => CustomPaint(painter: _DoughPainter(d.sx, d.sy, d.crust, want?.isFree ?? false ? null : want?.size, _toss.value)),
                ),
              ),
            ),
            if (_pin != null)
              Positioned(
                left: centre.dx - 230,
                top: _pin!.dy - 44,
                child: IgnorePointer(
                  child: Transform.translate(
                    offset: Offset((_pin!.dx - centre.dx) * .3, 0),
                    child: Image.asset('assets/images/equipment/rolling_pin.webp', width: 460, excludeFromSemantics: true),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              bottom: 0,
              child: RoundButton(icon: 'undo', label: 'Toss', color: 'yellow', size: 100, quiet: true, onTap: d.size == null ? null : _flip),
            ),
            Positioned(
              left: 8,
              bottom: 96,
              child: IgnorePointer(
                child: Text(
                  'Toss',
                  style: Type.title(28, color: Palette.cream).copyWith(shadows: Type.outline()),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: KeyedSubtree(
                key: ref.read(targetKeysProvider)('dough_ready'),
                child: Pulse(
                  on: want != null && d.size == want.size && d.crust == want.crust,
                  child: SketchButton(
                    text: d.size == null ? 'Roll!' : 'Ready ${d.size!.name[0].toUpperCase()}',
                    color: 'green',
                    height: 104,
                    fontSize: 38,
                    quiet: true,
                    onTap: d.size == null ? null : () => _n.act((g) => g.confirmDough()),
                  ),
                ),
              ),
            ),
            if (want != null && !want.isFree && d.crust != want.crust)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Text(
                    'This guest wants ${want.crust.name} crust',
                    textAlign: TextAlign.center,
                    style: Type.title(32, color: Palette.cream).copyWith(shadows: Type.outline()),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DoughPainter extends CustomPainter {
  const _DoughPainter(this.sx, this.sy, this.crust, this.want, this.toss);
  final double sx;
  final double sy;
  final CrustType crust;
  final PizzaSize? want;
  final double toss;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero), full = s.height / 2 * .97, up = math.sin(toss * math.pi);
    canvas.drawPath(wobblyCircle(c, full * 1.06, 3, amp: .03, sx: math.min(1.35, s.width / 2 / (full * 1.06))), Paint()..color = const Color(0x88FFF8E6));
    for (final (size, r) in const [(PizzaSize.small, .48), (PizzaSize.medium, .73), (PizzaSize.large, .97)]) {
      final on = size == want,
          ring = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = on ? 9 : 4
            ..strokeCap = StrokeCap.round
            ..color = on ? Palette.tomato : Palette.ink.withValues(alpha: .35);
      for (var i = 0; i < 28; i++) {
        canvas.drawArc(Rect.fromCircle(center: c, radius: full * r), i / 28 * 2 * math.pi, .13, false, ring);
      }
    }
    final lift = c - Offset(0, up * s.height * .42), k = full * (1 + up * .12), spin = toss * math.pi * 2, flat = 1 - up * .55;
    canvas.drawPath(wobblyCircle(c + Offset(0, 12 + up * 20), k * (1 - up * .3), 8, sx: sx, sy: sy), Paint()..color = const Color(0x40502E1E));
    canvas
      ..save()
      ..translate(lift.dx, lift.dy)
      ..scale(1, flat)
      ..rotate(toss == 1 ? 0 : spin);
    final shape = wobblyCircle(Offset.zero, k, 8, amp: .016, sx: sx, sy: sy);
    canvas
      ..drawPath(shape, Paint()..color = const Color(0xFFF6E2B8))
      ..save()
      ..clipPath(shape)
      ..drawPath(
        shape.shift(const Offset(-12, -14)),
        Paint()
          ..color = const Color(0x55B07A45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 26,
      )
      ..drawPath(wobblyCircle(Offset.zero, k * (1 - PizzaArt.rim(crust)), 9, sx: sx, sy: sy), Paint()..color = const Color(0x77FFFAEC))
      ..restore()
      ..drawPath(
        shape,
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      )
      ..restore();
    for (final (size, r) in const [(PizzaSize.small, .48), (PizzaSize.medium, .73), (PizzaSize.large, .97)]) {
      final t = TextPainter(
        text: TextSpan(
          text: size.name[0].toUpperCase(),
          style: Type.title(size == want ? 46 : 34, color: size == want ? Palette.tomato : Palette.inkSoft).copyWith(shadows: Type.outline(Palette.cream, 3)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, c + Offset(math.cos(-.62), math.sin(-.62)) * full * r - Offset(t.width / 2, t.height / 2));
      t.dispose();
    }
  }

  @override
  bool shouldRepaint(_DoughPainter o) => o.sx != sx || o.sy != sy || o.crust != crust || o.want != want || o.toss != toss;
}
